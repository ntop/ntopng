/*
 *
 * (C) 2013-26 - ntop.org
 *
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program; if not, write to the Free Software Foundation,
 * Inc., 59 Temple Place - Suite 330, Boston, MA 02111-1307, USA.
 *
 */

#include "ntop_includes.h"

static void traceHTTP(const struct mg_connection* const conn,
                      u_int16_t status_code); /* Forward */

#define USE_LUA
#include "../third-party/mongoose/mongoose.c"
#undef USE_LUA

// #define DEBUG
// #define DEBUG_CAPTIVE_PORTAL

extern "C" {
#include "lua.h"
#include "lauxlib.h"
#include "lualib.h"
};

static HTTPserver* httpserver;

#if defined(__APPLE__) && defined(__x86_64__)
/* macOS x64 workaround */
#undef NO_SSL_DL
#endif

/* ****************************************** */

static void traceHTTP(const struct mg_connection* const conn,
                      u_int16_t status_code) {
  if (ntop->getPrefs()->get_http_log_path()) {
    FILE* httpLogAccesFile = fopen(ntop->getPrefs()->get_http_log_path(), "a");

    /* We open/close the file so logrotate can operate if configured */
    if (httpLogAccesFile != NULL) {
      struct mg_request_info* request_info =
          (struct mg_request_info*)mg_get_request_info(
              (struct mg_connection*)conn);
      char buf[64], theDate[32];
      const char *user_agent = NULL, *referer = NULL;
      time_t theTime = time(NULL);
      struct tm result;

      for (int i = 0; i < request_info->num_headers; i++) {
        if (strcasecmp(request_info->http_headers[i].name, "User-Agent") == 0) {
          user_agent = request_info->http_headers[i].value;
        } else if (strcasecmp(request_info->http_headers[i].name, "Referer") ==
                   0) {
          referer = request_info->http_headers[i].value;
        }

        if (user_agent && referer) break;
      }

      strftime(theDate, 32, "%d/%b/%Y %H:%M:%S",
               localtime_r(&theTime, &result));
      fprintf(httpLogAccesFile,
              "%s - %s [%s] \"%s %s HTTP/%s\" %u \"%s\" \"%s\"\n",
              Utils::intoaV4((unsigned int)conn->request_info.remote_ip, buf,
                             sizeof(buf)),
              request_info->remote_user ? request_info->remote_user : "-",
              theDate, request_info->request_method, request_info->uri,
              request_info->http_version, status_code, referer ? referer : "",
              user_agent ? user_agent : "");

      fclose(httpLogAccesFile);
    }
  }
}

/* ****************************************** */

/*
 * Send error message back to a client.
 */
int send_error(struct mg_connection* conn, int status, const char* reason,
               const char* fmt, ...) {
  va_list ap;

  conn->status_code = status;

  (void)mg_printf(conn,
                  "HTTP/1.1 %d %s\r\n"
                  "Server: ntopng %s (%s)\r\n"
                  "Content-Type: text/html\r\n"
                  "Connection: close\r\n"
                  "\r\n",
                  status, reason, PACKAGE_VERSION, PACKAGE_MACHINE);

  traceHTTP(conn, status);

  /* Errors 1xx, 204 and 304 MUST NOT send a body */
  if (status > 199 && status != 204 && status != 304) {
    char buf[BUFSIZ];
    int len;

    conn->num_bytes_sent = 0;
    va_start(ap, fmt);
    len = mg_vsnprintf(conn, buf, sizeof(buf), fmt, ap);
    va_end(ap);
    conn->num_bytes_sent += mg_write(conn, buf, len);

    if (ntop->getTrace()->get_trace_level() >= TRACE_LEVEL_INFO)
      cry(conn, "%s", buf);
    else
      cry_connection(conn, buf);
  }

  return (1);
}

/* ****************************************** */

/*
 * Send a static "starting up" page to the browser.
 */
static int send_starting_up_page(struct mg_connection *conn) {
  char path[MAX_PATH];
  FILE *fd;

  snprintf(path, sizeof(path), "%s/startup.html", ntop->get_docs_dir());

  if ((fd = fopen(path, "rb")) != NULL) {
    char buf[BUFSIZ], message[1024];
    size_t len = fread(buf, 1, sizeof(buf) - 1, fd);
    char *marker;
    size_t head_len = len;

    fclose(fd);
    buf[len] = '\0';
    message[0] = '\0';

    /* What a long startup task is doing, written at the marker of the page */
    if ((marker = strstr(buf, STARTUP_MESSAGE_MARKER)) != NULL) {
      head_len = marker - buf;

      if (ntop->getRedis())
        ntop->getRedis()->get((char *)STARTUP_MESSAGE_KEY, message, sizeof(message));
    }

    conn->status_code = 503;
    mg_printf(conn,
              "HTTP/1.1 503 Service Unavailable\r\n"
              "Server: ntopng %s (%s)\r\n"
              "Content-Type: text/html\r\n"
              "Content-Length: %u\r\n"
              "Connection: close\r\n"
              "\r\n",
              PACKAGE_VERSION, PACKAGE_MACHINE, (unsigned int)(len + strlen(message)));
    mg_write(conn, buf, head_len);
    mg_write(conn, message, strlen(message));
    mg_write(conn, &buf[head_len], len - head_len);
    return 1;
  } else {
    /* Fallback in case startup.html is not found */
    return (send_error(conn, 503, "Service Unavailable", "%s",
              "<html><head><meta http-equiv=\"refresh\" "
              "content=\"3\"></head><body><center><H3>We're almost "
              "ready...</H3><center>"
              "<p>ntopng is unable to serve requests at this time "
              "(possibly starting up or shutting down). Please hold on.\n"
              "</body></html>"));
  }
}

/* ****************************************** */

const char* get_secure_cookie_attributes(
    const struct mg_request_info* request_info) {
  if (request_info->is_ssl)
    return " HttpOnly; SameSite=lax; Secure";
  else
    return " HttpOnly; SameSite=lax";
}

/* ****************************************** */

#ifndef HAVE_NEDGE
static void redirect_to_ssl(struct mg_connection* conn,
                            const struct mg_request_info* request_info) {
  const char* host = mg_get_header(conn, "Host");

  if (host != NULL) {
    const char* p = strchr(host, ':');

    if (p)
      mg_printf(conn,
                "HTTP/1.1 302 Found\r\n"
                "Server: ntopng %s (%s)\r\n"
                "Location: https://%.*s:%u/%s\r\n\r\n",
                PACKAGE_VERSION, PACKAGE_MACHINE, (int)(p - host), host,
                ntop->getPrefs()->get_https_port(), request_info->uri);
    else
      mg_printf(conn,
                "HTTP/1.1 302 Found\r\n"
                "Server: ntopng %s (%s)\r\n"
                "Location: https://%s:%u/%s\r\n\r\n",
                PACKAGE_VERSION, PACKAGE_MACHINE, host,
                ntop->getPrefs()->get_https_port(), request_info->uri);

    traceHTTP(conn, 302);
  } else {
    mg_printf(conn, "%s", "HTTP/1.1 500 Error\r\n\r\nHost: header is not set");
    traceHTTP(conn, 500);
  }
}
#endif

/* ****************************************** */

static int get_secure_random(void *dest, size_t size);

/* Generates a random token to protect against CSRF attacks.
 * See ntop_get_csrf_value for more details. */
static void generate_csrf_token(char* csrf) {
#ifdef __OpenBSD__
  char random_a[32], random_b[32];

  snprintf(random_a, sizeof(random_a), "%d", arc4random());
  snprintf(random_b, sizeof(random_b), "%lu", time(NULL) * arc4random());

  mg_md5(csrf, random_a, random_b, (char *) NULL);
#else
  unsigned char random_data[16]; /* 128 bits of entropy */
  char random_str[(sizeof(random_data) * 2) + 1];

  if (get_secure_random(random_data, sizeof(random_data)) == 0) {
    for (u_int i = 0; i < sizeof(random_data); i++)
      snprintf(&random_str[i * 2], 3, "%02x", random_data[i]);
  } else {
    snprintf(random_str, sizeof(random_str), "%d-%lu", rand(),
             (unsigned long)time(NULL));
  }

  mg_md5(csrf, random_str, (char *) NULL);
#endif
}

/* ****************************************** */

/* The origin (scheme://Host) and the RP ID (Host without the port) a passkey is
   bound to, from the request: the same for the registration and the login */
void HTTPserver::getWebAuthnOrigin(struct mg_connection* conn, char* origin,
                                   size_t origin_len, char* rp_id,
                                   size_t rp_id_len) {
  const char* host = mg_get_header(conn, "Host");

  if (!host) host = "localhost";

  snprintf(origin, origin_len, "%s://%s",
           mg_get_request_info(conn)->is_ssl ? "https" : "http", host);
  snprintf(rp_id, rp_id_len, "%.*s", (int)strcspn(host, ":"), host);
}

/* ****************************************** */

bool HTTPserver::authorized_localhost_user_login(
    const struct mg_connection* conn) {
  if (ntop->getPrefs()->is_localhost_users_login_disabled() &&
      (conn->request_info.remote_ip == 0x7F000001 /* 127.0.0.1 */))
    return true;

  return false;
}

/* ****************************************** */

void HTTPserver::traceLogin(const char* user, const char* method,
                            bool authorized) {
  if (ntop->getSystemInterface()
      /* Can be NULL during startup so check is necessary */
      && ntop->getSystemInterface()->getAlertsQueue())
    ntop->getSystemInterface()->getAlertsQueue()->pushLoginTrace(user, method,
                                                                 authorized);
}

/* ****************************************** */

#if defined(_WIN32)
#include <windows.h>
#include <bcrypt.h>
#pragma comment(lib, "bcrypt.lib")
#elif defined(__APPLE__) || defined(__FreeBSD__)
#include <stdlib.h> // for arc4random_buf
#else
#include <sys/random.h> // for getrandom on Linux
#include <fcntl.h>
#include <unistd.h>
#endif

/*
 * Fills 'dest' with 'size' bytes of cryptographically secure random data.
 * Returns 0 on success, -1 on failure.
 */
static int get_secure_random(void *dest, size_t size) {
#if defined(_WIN32)
  // Windows: Use BCryptGenRandom
  if (BCryptGenRandom(NULL, (PUCHAR)dest, (ULONG)size, BCRYPT_USE_SYSTEM_PREFERRED_RNG) >= 0) {
    return(0);
  }
#elif defined(__APPLE__) || defined(__FreeBSD__)
  // macOS/BSD: Use arc4random (always seeded, doesn't fail)
  arc4random_buf(dest, size);
  
  return(0);
#else
  // Linux/POSIX: Try getrandom() syscall first
  ssize_t res = getrandom(dest, size, 0);
  if (res == (ssize_t)size)
    return(0);
  
  // Fallback: Read /dev/urandom directly
  int fd = open("/dev/urandom", O_RDONLY);
  if (fd != -1) {
    ssize_t amount = read(fd, dest, size);

    close(fd);

    if (amount == (ssize_t)size)
      return(0);
  }
#endif

  return(-1);
}

/* ****************************************** */

// Generate session ID. buf must be 33 bytes in size.
// Note that it is easy to steal session cookies by sniffing traffic.
// This is why all communication must be SSL-ed.
static void generate_session_id(char* buf, const char* user,
                                const char* group) {
  unsigned char random_data[32]; /* 256 bits of entropy */
  char random_str[(sizeof(random_data) * 2) + 1];

  if (get_secure_random(random_data, sizeof(random_data)) == 0) {
    /* mg_md5() expects NUL-terminated strings: hex encode the raw bytes
       so that no random byte can be read as a terminator */
    for (u_int i = 0; i < sizeof(random_data); i++)
      snprintf(&random_str[i * 2], 3, "%02x", random_data[i]);
  } else {
    NetworkInterface *i = ntop->getInterfaceAtId(0);
    u_int32_t num_pkts;

    srand((int)time(0));

    num_pkts = (i != NULL) ? i->getNumPackets() : rand();
    snprintf(random_str, sizeof(random_str), "%d-%u-%s",
	     rand(), num_pkts, user);
  }

  mg_md5(buf, random_str, user, group, (char *) NULL);
}

/* ****************************************** */

// Create a new session generating a Session ID that can be used as Cookie
// Returns false if the session cannot be created
static bool create_session(const char* user, const char* group, bool localuser,
                           char* session_id, u_int session_id_size,
                           u_int session_duration) {
  char key[256];
  char csrf[NTOP_CSRF_TOKEN_LENGTH];
  char val[128];

  /* '|' separates the fields of the session read by getAuthorizedUser(): in a
     user or group (e.g. from an external authenticator) it would set the
     fields that follow */
  if (strchr(user, '|') || strchr(group, '|')) {
    ntop->getTrace()->traceEvent(
        TRACE_WARNING, "[HTTP] Invalid user or group: session not created");
    session_id[0] = '\0';
    return (false);
  }

  generate_session_id(session_id, user, group);
  generate_csrf_token(csrf);

  // ntop->getTrace()->traceEvent(TRACE_ERROR, "==> %s", session_id);

  /* Save session in redis */
  snprintf(key, sizeof(key), "ntopng.cache.sessions.%s", session_id);
  snprintf(val, sizeof(val), "%s|%s|%s|%c", user, group, csrf,
           localuser ? '1' : '0');

  ntop->getRedis()->set(key, val, session_duration);
  ntop->getTrace()->traceEvent(TRACE_INFO, "[HTTP] Set session ntopng.cache.sessions.%s",
                               session_id);

  HTTPserver::traceLogin(user, localuser ? "local" : "remote", true);

  return (true);
}

/* ****************************************** */

static bool isLocalReferer(const char* referer) {
  const unsigned char* p;

  if ((referer == NULL) || (referer[0] != '/') || (referer[1] == '/') ||
      (referer[1] == '\\'))
    return (false);

  for (p = (const unsigned char*)referer; *p != '\0'; p++)
    if ((*p < ' ') || (*p == 0x7F)) return (false);

  return (true);
}

/* ****************************************** */

// Create a new session for a login: returns 1 when it has been created, 0 when
// no session is needed (no cookie to send), -1 on error. Called holding the
// users lock (see Ntop::get_users_lock), as what invalidates sessions
static int create_login_session(const struct mg_connection* const conn,
                                const char* user, const char* group,
                                bool localuser, char* session_id,
                                u_int session_id_size,
                                u_int* session_duration) {
  if (!strncmp(mg_get_request_info((struct mg_connection*)conn)->uri,
               LIVE_TRAFFIC_URL, strlen(LIVE_TRAFFIC_URL)) ||
      !strncmp(mg_get_request_info((struct mg_connection*)conn)->uri,
               POOL_MEMBERS_ASSOC_URL, strlen(POOL_MEMBERS_ASSOC_URL)))
    return (0);

  if (HTTPserver::authorized_localhost_user_login(conn)) return (0);

  // do_auto_logout() is the getter for the command-line specified
  // preference that defaults to true (i.e., auto_logout is enabled by default)
  // If do_auto_logout() is disabled, then the runtime auto logout preference
  // is taken into account.
  // If do_auto_logout() is false, then the auto logout is disabled regardless
  // of runtime preferences.
  if (!ntop->getPrefs()->do_auto_logout() ||
      !ntop->getPrefs()->do_auto_logout_at_runtime())
    *session_duration = EXTENDED_HTTP_SESSION_DURATION;
  else
    *session_duration = ntop->getPrefs()->get_auth_session_duration();

  return (create_session(user, group, localuser, session_id, session_id_size,
                         *session_duration)
              ? 1
              : -1);
}

/* ****************************************** */

// Send the response of a login: the Cookie of the session created by
// create_login_session() (rc), or an error
static void send_session_cookie(const struct mg_connection* const conn, int rc,
                                const char* session_id,
                                u_int session_duration, const char* referer) {
  char session_key[32];
  std::string safe_referer;

  if (rc == 0) return;

  if (rc < 0) {
    send_error((struct mg_connection*)conn, 403 /* Forbidden */, "Forbidden",
               "Login denied");
    return;
  }

  Utils::make_session_key(session_key, sizeof(session_key));

  /* Never back to the logout page: refreshing it before its redirect to the
     login makes it the referer, and the user would be logged out again */
  const char* prefix = ntop->getPrefs()->get_http_prefix();
  size_t prefix_len = strlen(prefix);
  const char* referer_path =
      (referer && prefix_len && !strncmp(referer, prefix, prefix_len))
          ? referer + prefix_len
          : referer;
  bool to_logout = referer_path &&
                   !strncmp(referer_path, LOGOUT_URL, strlen(LOGOUT_URL));

  if (isLocalReferer(referer) && !to_logout)
    safe_referer = referer;
  else
    safe_referer = std::string(ntop->getPrefs()->get_http_prefix()) + "/";

  /* http://en.wikipedia.org/wiki/HTTP_cookie */
  mg_printf(
      (struct mg_connection*)conn,
      "HTTP/1.1 302 Found\r\n"
      "Server: ntopng %s (%s)\r\n"
      "Set-Cookie: %s=%s; path=/; HttpOnly; max-age=%u;%s\r\n"  // Session ID
      "Location: %s\r\n\r\n",
      PACKAGE_VERSION, PACKAGE_MACHINE, session_key, session_id,
      session_duration,
      get_secure_cookie_attributes(
          mg_get_request_info((struct mg_connection*)conn)),
      safe_referer.c_str());

  traceHTTP(conn, 302);
}

/* ****************************************** */

// Create a new session and set the session Cookie
static void set_session_cookie(const struct mg_connection* const conn,
                               const char* user, const char* group,
                               bool localuser, const char* referer) {
  char session_id[64];
  u_int session_duration = 0;
  int rc;

  ntop->get_users_lock()->lock(__FILE__, __LINE__);
  rc = create_login_session(conn, user, group, localuser, session_id,
                            sizeof(session_id), &session_duration);
  ntop->get_users_lock()->unlock(__FILE__, __LINE__);

  send_session_cookie(conn, rc, session_id, session_duration, referer);
}

/* ****************************************** */

static void get_qsvar(const struct mg_request_info* request_info,
                      const char* name, char* dst, size_t dst_len) {
  const char* qs = request_info->query_string;
  mg_get_var(qs, strlen(qs == NULL ? "" : qs), name, dst, dst_len);
}

/* ****************************************** */

#ifdef HAVE_NEDGE
static int checkCaptive(const struct mg_connection* conn,
                        const struct mg_request_info* request_info,
                        char* username, char* password, char* label) {
  if (ntop->getPrefs()->isCaptivePortalEnabled() &&
      ntop->isCaptivePortalUser(username)) {
    /*
      This user logged onto ntopng via the captive portal
    */
    u_int16_t host_pool_id;
    char buf[32];

    ntop->getTrace()->traceEvent(
#ifdef DEBUG_CAPTIVE_PORTAL
        TRACE_NORMAL,
#else
        TRACE_INFO,
#endif
        "[CAPTIVE] %s @ %s/%08X [Redirecting to %s%s]", username,
        Utils::intoaV4((unsigned int)conn->request_info.remote_ip, buf,
                       sizeof(buf)),
        (unsigned int)conn->request_info.remote_ip,
        mg_get_header(conn, "Host") ? mg_get_header(conn, "Host") : (char*)"",
        request_info->uri);

    char bridge_interface[32];

    if (!ntop->getUserAllowedIfname(username, bridge_interface,
                                    sizeof(bridge_interface)))
      return (0);

    ntop->getUserHostPool(username, &host_pool_id);

    if (!ntop->addIPToLRUMatches(
            htonl((unsigned int)conn->request_info.remote_ip), host_pool_id,
            label, bridge_interface))
      return (0);

    /* Success */
    return (1);
  }

  return (0);
}
#endif

/* ****************************************** */

#ifdef HAVE_NEDGE
static void checkInformativeCaptive(
    const struct mg_connection* conn,
    const struct mg_request_info* request_info) {
#ifdef DEBUG
  char buf[32];

  ntop->getTrace()->traceEvent(
      TRACE_NORMAL, "[CAPTIVE] @ %s/%08X [Redirecting to %s%s]",
      Utils::intoaV4((unsigned int)conn->request_info.remote_ip, buf,
                     sizeof(buf)),
      (unsigned int)conn->request_info.remote_ip,
      mg_get_header(conn, "Host") ? mg_get_header(conn, "Host") : (char*)"",
      request_info->uri);
#endif

  ntop->addToNotifiedInformativeCaptivePortal(
      htonl((unsigned int)conn->request_info.remote_ip));
}
#endif

/* ****************************************** */

static int isWhitelistedURI(const char* uri) {
  /* URL whitelist */
  if ((!strcmp(uri, LOGIN_URL)) || (!strcmp(uri, AUTHORIZE_URL)) ||
      (!strcmp(uri, MFA_AUTHORIZE_URL)) || (!strcmp(uri, MFA_VERIFY_URL)) ||
      (!strcmp(uri, WEBAUTHN_AUTHORIZE_URL)) || (!strcmp(uri, WEBAUTHN_VERIFY_URL)) ||
      (!strcmp(uri, LOCALE_URL))
#ifdef NTOPNG_PRO
      || (!strcmp(uri, OIDC_START_URL)) || (!strcmp(uri, OIDC_CALLBACK_URL))
#endif
#ifdef HAVE_NEDGE
      || (!strcmp(uri, HOTSPOT_DETECT_URL)) ||
      (!strcmp(uri, HOTSPOT_DETECT_LUA_URL)) ||
      (!strcmp(uri, ntop->getPrefs()->getCaptivePortalUrl())) ||
      (!strcmp(uri, KINDLE_WIFISTUB_URL))
#endif
  ) {
    // ntop->getTrace()->traceEvent(TRACE_NORMAL, "Uri whitelisted requested:
    // %s", uri);
    return (1);
  } else {
    // ntop->getTrace()->traceEvent(TRACE_NORMAL, "Uri greylisted requested:
    // %s", uri);
    return (0);
  }
}

/* ****************************************** */

#ifdef NO_SSL_DL /* see configure.seed */
/* Random secret used to compute the CSRF token of the users authenticated with
 * a client certificate, see getAuthorizedUser. Generated once at startup, never
 * sent to clients. */
static char x509_csrf_secret[65];

static void generate_x509_csrf_secret() {
  unsigned char random_data[32]; /* 256 bits of entropy */

  if (get_secure_random(random_data, sizeof(random_data)) == 0) {
    /* Hex encode so the secret is a NUL-terminated string for mg_md5() */
    for (u_int i = 0; i < sizeof(random_data); i++)
      snprintf(&x509_csrf_secret[i * 2], 3, "%02x", random_data[i]);
  } else
    generate_csrf_token(x509_csrf_secret);
}

/* ****************************************** */

static bool ssl_client_x509_auth(
    const struct mg_connection* const conn,
    const struct mg_request_info* const request_info, char* const username,
    char* const group, bool* const localuser) {
  bool ret = false;
  X509* cert = NULL;
  const X509_NAME* subj = NULL;
  char subject[256];
  char key[CONST_MAX_LEN_REDIS_KEY];

  ntop->getTrace()->traceEvent(TRACE_INFO,
                               "Client X.509 certificate auth: checking...");

  if ((cert = SSL_get_peer_certificate(conn->ssl))) {
    if ((subj = X509_get_subject_name(cert))) {
      X509_NAME_oneline(subj, subject, sizeof(subject));

      ntop->getTrace()->traceEvent(
          TRACE_INFO, "Client X.509 certificate subject name: '%s'", subject);

      if (SSL_get_verify_result(conn->ssl) == X509_V_OK &&
          X509_NAME_get_text_by_NID((X509_NAME *)subj, NID_commonName, username,
                                    NTOP_USERNAME_MAXLEN) >= 0) {
        snprintf(key, sizeof(key), CONST_STR_USER_GROUP, username);

        ntop->getTrace()->traceEvent(
            TRACE_INFO, "Client X.509 certificate CN: '%s'", username);

        bool group_exists =
            ntop->getRedis()->get(key, group, NTOP_GROUP_MAXLEN) >= 0;

        if (ntop->existsUser(username) && group_exists) {
          *localuser = true;
          ntop->getTrace()->traceEvent(
              TRACE_INFO,
              "SSL user authenticated [username: %s][group: %s][subject: %s]",
              username, group, subject);

          ret = true;
        } else {
          ntop->getTrace()->traceEvent(
              TRACE_INFO,
              "Client X.509 certificate auth: user not found "
              "[user: %s]",
              username);
        }
      } else {
        ntop->getTrace()->traceEvent(
            TRACE_INFO,
            "Client X.509 certificate auth: "
            "unknow certificate or missing NID_commonName "
            "[subject: %s]",
            subject);
      }
    } else {
      ntop->getTrace()->traceEvent(
          TRACE_INFO,
          "Client X.509 certificate auth: could not get subject name");
    }

    X509_free(cert);
  } else {
    ntop->getTrace()->traceEvent(
        TRACE_INFO, "Client X.509 certificate auth: could not get certificate");
  }

  if (!ret) username[0] = '\0', group[0] = '\0';

  return ret;
};
#endif

/* ****************************************** */

// Check a username/password pair sent along with a request (HTTP Basic auth or
// user/password cookies) rather than through the login form. No second factor
// can be asked here, so the password alone is not enough for users who enabled
// MFA or a Passkey: they need a session (see authorize) or an API token.
static int checkRequestUserPassword(struct mg_connection* conn, char* username,
                                    const char* password, char* group,
                                    bool* localuser) {
  bool redirect_to_change_pwd;

  /* User names are lowercase (see authorize) */
  Utils::stringtolower(username);

  if (!ntop->checkGuiUserPassword(conn, username, password, group, localuser,
                                  &redirect_to_change_pwd))
    return (0);

  if (ntop->isWebAuthnEnabled(username) || ntop->isTOTPEnabled(username)) {
    ntop->getTrace()->traceEvent(
        TRACE_INFO, "[HTTP] Password-only login denied for %s (MFA enabled)",
        username);
    HTTPserver::traceLogin(username, NULL, false);
    username[0] = '\0', group[0] = '\0', *localuser = false;
    return (0);
  }

  return (1);
}

/* ****************************************** */

// Return 1 if request is authorized, 0 otherwise.
// If 1 is returned, the username parameter will contain the authenticated user,
// which can also be "" or NTOP_NOLOGIN_USER .
static int getAuthorizedUser(struct mg_connection* conn,
                             const struct mg_request_info* request_info,
                             char* username, ssize_t username_len, char* group,
                             char* csrf, bool* localuser) {
  char session_id[NTOP_SESSION_ID_LENGTH];
  char key[64], val[128], session_key[32];
  char password[MAX_PASSWORD_LEN];
  char localuser_ch;
  const char* auth_header_p;
  string auth_type = "", auth_string = "";
  bool user_login_disabled = !ntop->getPrefs()->is_users_login_enabled() ||
                             HTTPserver::authorized_localhost_user_login(conn);

  /* Default */
  username[0] = '\0';
  group[0] = '\0';
  *localuser = false;
  /* Default assumes a token not associated to a session. When the user logs
     using a session, the session CSRF token read from Redis is used instead. */
  snprintf(csrf, NTOP_CSRF_TOKEN_LENGTH, "%s", NTOP_CSRF_TOKEN_NO_SESSION);

#ifdef DEBUG
  ntop->getTrace()->traceEvent(
      TRACE_NORMAL, "Check Auth [URI: %s][Query: %s]", request_info->uri,
      request_info->query_string ? request_info->query_string : "");
#endif

#ifdef HAVE_NEDGE
  /*
    iOS / MacOS
    1. HOTSPOT_DETECT_URL        "/hotspot-detect.html"
    2. HOTSPOT_DETECT_LUA_URL    "/lua/hotspot-detect.lua"
    3. CAPTIVE_PORTAL_URL        "/lua/captive_portal.lua"
    4. AUTHORIZE_CAPTIVE_LUA_URL "/lua/authorize_captive.lua"
    5. logged in

    Kindle
    1. KINDLE_WIFISTUB_URL
  */
  if (strcmp(request_info->uri, AUTHORIZE_CAPTIVE_LUA_URL) == 0) {
    /* A captive portal request has been issued to the authorization url */

    if (ntop->getPrefs()->isInformativeCaptivePortalEnabled()) {
      /* If the captive portal is just informative, there's no need to check
         any username or password. The request per se means the internet user
         has accepted the 'terms of service'. */
      checkInformativeCaptive(conn, request_info);
      return (1);
    } else {
      /* Here the captive portal is not just informative; it requires
         authentication. For this reason it is necessary to check submitted
         username and password. */
      if (strcmp(request_info->request_method, "POST") == 0) {
        char post_data[2048];
        char label[128];
        int post_data_len = mg_read(conn, post_data, sizeof(post_data));
        bool success;

        if (post_data_len < 0) post_data_len = 0; /* Read error or timeout */
        label[0] = '\0';

        mg_get_var(post_data, post_data_len, "username", username,
                   username_len);
        mg_get_var(post_data, post_data_len, "password", password,
                   sizeof(password));
        mg_get_var(post_data, post_data_len, "label", label, sizeof(label));

        success = (ntop->checkCaptiveUserPassword(username, password, group) &&
                   checkCaptive(conn, request_info, username, password, label));

#ifdef DEBUG_CAPTIVE_PORTAL
        ntop->getTrace()->traceEvent(TRACE_NORMAL, "Check Captive: %s",
                                     success ? "AUTHORIZED" : "NOT authorized");
#endif

        return success;
      }
    }
  }
#endif

  if (
#ifdef HAVE_NEDGE
      (strcmp(request_info->uri, CAPTIVE_PORTAL_LOGOUT_URL) == 0) ||
#endif
      user_login_disabled) {
    strncpy(username, NTOP_NOLOGIN_USER, NTOP_USERNAME_MAXLEN);
    username[NTOP_USERNAME_MAXLEN - 1] = '\0';
    return (1);
  }

#ifdef NO_SSL_DL
  /* Try to authenticate using client TLS/SSL certificate */
  if (request_info->is_ssl && ntop->getPrefs()->is_client_x509_auth_enabled() &&
      ssl_client_x509_auth(conn, request_info, username, group, localuser)) {
    /* As with a session cookie, the certificate is sent by the browser on its
       own, also for requests originated by another site, thus the CSRF token
       is mandatory and NTOP_CSRF_TOKEN_NO_SESSION must not be left in csrf.
       There is no session to read the token from, so it is computed out of
       the username and of a secret that never leaves ntopng. */
    mg_md5(csrf, x509_csrf_secret, username, (char *) NULL);
    return (1);
  }
#endif

  /* Try to decode Authorization header if present */
  auth_header_p = mg_get_header(conn, "Authorization");
  string auth_header = auth_header_p ? auth_header_p : "";
  istringstream iss(auth_header);
  getline(iss, auth_type, ' ');

  if (auth_type == "Basic") {
    string decoded_auth, user_s = "", pword_s = "";
    /* In case auth type is Basic, info are encoded in base64 */
    getline(iss, auth_string, ' ');
    decoded_auth = Utils::base64_decode(auth_string);
    istringstream authss(decoded_auth);

    getline(authss, user_s, ':');
    getline(authss, pword_s, ':');

    strncpy(username, user_s.c_str(), NTOP_USERNAME_MAXLEN);
    username[NTOP_USERNAME_MAXLEN - 1] = '\0';
    return checkRequestUserPassword(conn, username, pword_s.c_str(), group,
                                    localuser);
  } else if (auth_type == "Token" || auth_type == "Bearer") {
    char user_api_token[NTOP_SESSION_ID_LENGTH];

    getline(iss, auth_string, ' ');

    /* The token must (still) be the one of an existing user */
    if ((ntop->getRedis()->hashGet(NTOPNG_API_TOKEN_PREFIX, auth_string.c_str(),
                                   username, username_len) < 0) ||
        (username[0] == '\0') ||
        !ntop->getUserAPIToken(username, user_api_token,
                               sizeof(user_api_token)) ||
        (strcmp(user_api_token, auth_string.c_str()) != 0)) {
      username[0] = '\0';
      ntop->getTrace()->traceEvent(TRACE_INFO,
                                   "[HTTP] Unknown authorization %s token %s",
                                   auth_type.c_str(), auth_string.c_str());
      return (0);
    } else {
      // ntop->getTrace()->traceEvent(TRACE_NORMAL, "[HTTP] User %s authorized
      // using token", username);
      ntop->getUserGroupLocal(username, group);
      group[NTOP_GROUP_MAXLEN - 1] = '\0';
      *localuser = true; /* API tokens are only issued to local users */
      return (1);
    }
  }

  Utils::make_session_key(session_key, sizeof(session_key));
  /* NOTE: this is the only cookie needed for gui authentication */
  mg_get_cookie(conn, session_key, session_id, sizeof(session_id));

  if (session_id[0] == '\0') {
    /*
       Try also with 'session' in case this comes from the REST API
       otherwise we need to refresh it by re-logging again
    */
    if ((strncmp(request_info->uri, "/lua/rest/", 10) == 0) ||
        (strncmp(request_info->uri, "/lua/pro/rest/", 14) == 0))
      mg_get_cookie(conn, "session", session_id, sizeof(session_id));
  }

  if (session_id[0] == '\0') {
    /* Explicit username + password */
    mg_get_cookie(conn, "user", username, NTOP_USERNAME_MAXLEN);
    mg_get_cookie(conn, "password", password, sizeof(password));

    if (username[0] && password[0])
      return (checkRequestUserPassword(conn, username, password, group,
                                       localuser));
  }

  /* Important: validate the session */
  snprintf(key, sizeof(key), "ntopng.cache.sessions.%s", session_id);

  val[0] = '\0';
  if ((ntop->getRedis()->get(key, val, sizeof(val), true) < 0) || (!val[0])) {
    ntop->getTrace()->traceEvent(TRACE_INFO, "[HTTP] Session %s is expired",
                                 session_id);
    return (0);
  }

  snprintf(key, sizeof(key), "%%%d[^|]|%%%d[^|]|%%%d[^|]|%%c",
           NTOP_USERNAME_MAXLEN - 1, NTOP_GROUP_MAXLEN - 1,
           NTOP_CSRF_TOKEN_LENGTH - 1);

  if (sscanf(val, key, username, group, csrf, &localuser_ch) != 4) {
    ntop->getTrace()->traceEvent(
        TRACE_INFO, "[HTTP] Old Session format %s not supported", session_id);
    return (0);
  }

  username[NTOP_USERNAME_MAXLEN - 1] = '\0';
  group[NTOP_GROUP_MAXLEN - 1] = '\0';
  csrf[NTOP_CSRF_TOKEN_LENGTH - 1] = '\0';
  *localuser = (localuser_ch == '1' ? true : false);

  // ntop->getTrace()->traceEvent(TRACE_NORMAL, "[HTTP] Session %s successfully
  // authenticated for %s", session_id, username);

  // NOTE: no sense to extend the session here, since the user browser cookie
  // will expire anyway!
  // ntop->getRedis()->expire(key, HTTP_SESSION_DURATION); /* Extend session */
  // ntop->getTrace()->traceEvent(TRACE_INFO, "[HTTP] Session %s (for %s) is ok,
  // extended for %u sec", session_id, username, HTTP_SESSION_DURATION);

  return (1);
}

/* ****************************************** */

static bool isRootURL(char* url) {
  if (!strcmp(url, "/"))
    return (true);
  else
    return (false);
}

/* ****************************************** */

#ifdef HAVE_NEDGE
static int isCaptiveConnection(struct mg_connection* conn) {
  return (ntop->getPrefs()->isCaptivePortalEnabled() &&
          (ntohs(conn->client.lsa.sin.sin_port) == CAPTIVE_PORTAL_PORT));
}

/* ****************************************** */

static bool isCaptiveURL(char* url) {
  return (strcmp(url, KINDLE_WIFISTUB_URL) == 0 ||
          strcmp(url, HOTSPOT_DETECT_URL) == 0 ||
          strcmp(url, HOTSPOT_DETECT_LUA_URL) == 0 ||
          strcmp(url, ntop->getPrefs()->getCaptivePortalUrl()) == 0 ||
          strcmp(url, AUTHORIZE_CAPTIVE_LUA_URL) == 0 || isRootURL(url));
}
#endif

/* ****************************************** */

static bool isStaticResourceUrl(const struct mg_request_info* request_info,
                                u_int len) {
  if ((len >= 3 && (!strncmp(&request_info->uri[len - 3], ".js", 3))) ||
      (len >= 4 && (!strncmp(&request_info->uri[len - 4], ".css", 4) ||
                    !strncmp(&request_info->uri[len - 4], ".map", 4) ||
                    !strncmp(&request_info->uri[len - 4], ".ttf", 4))) ||
      (len >= 6 && (!strncmp(&request_info->uri[len - 6], ".woff2", 6))) ||
      /* Requested by the browsers also on the login page (it was redirected to it) */
      (!strcmp(request_info->uri, "/favicon.ico")))
    return true;

  return false;
}

/* ****************************************** */

/* The directory of the TLS certificate (see check_ssl_cert()) is inside the
   document root: whatever is stored there (private keys, CAs, backups...)
   must never be served, regardless of the file name/extension */
static bool isSSLCertDirUrl(const char* uri) {
  const char* p = uri;

  while ((p = strcasestr(p, "ssl")) != NULL) {
    /* ssl as a directory of the path (Windows also accepts \ as separator) */
    if ((p > uri) && ((p[-1] == '/') || (p[-1] == '\\')) &&
        ((p[3] == '/') || (p[3] == '\\')))
      return true;

    p++;
  }

  return false;
}

/* ****************************************** */

#ifdef HAVE_NEDGE
/* addr corresponds to the LAN interface address */
void HTTPserver::addCaptiveRedirectAddress(const char* addr) {
  // TODO handle multiple LAN/addresses
  if (captive_redirect_addr) free(captive_redirect_addr);
  captive_redirect_addr = strdup(addr);
}

/* ****************************************** */

const char* HTTPserver::getCaptiveLoginAddress(char* buf, int buf_size,
                                               const char* ip,
                                               bool* custom_url) {
  buf[0] = '\0';

  /* Check for custom captive portal page */
  if (ntop->getPrefs()->isInformativeCaptivePortalEnabled())
    ntop->getRedis()->get((char*)CONST_PREFS_INFORM_URL, buf, buf_size, true);

  if (buf[0] == '\0') {
    /* Use the default captive portal login page in ntopng */
    snprintf(buf, buf_size, "http://%s:%u%s%s", ip, CAPTIVE_PORTAL_PORT,
             ntop->getPrefs()->get_http_prefix(),
             ntop->getPrefs()->getCaptivePortalUrl());
  } else {
    *custom_url = true;
  }

  return buf;
}

/* ****************************************** */

const char* HTTPserver::getWisprCaptiveData(char* buf, int buf_size,
                                            const char* captive_login_url) {
  const char* name = ntop->getPro()->get_product_name();

  snprintf(buf, buf_size,
           "<HTML>\n\
<!--\n\
<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n\
<WISPAccessGatewayParam xmlns:xsi=\"http://www.w3.org/2001/XMLSchema-instance\"\n\
  xsi:noNamespaceSchemaLocation=\"http://www.acmewisp.com/WISPAccessGatewayParam.xsd\">\n\
  <Redirect>\n\
    <AccessProcedure>1.0</AccessProcedure>\n\
    <AccessLocation>%s Network</AccessLocation>\n\
    <LocationName>%s</LocationName>\n\
    <LoginURL>%s</LoginURL>\n\
    <MessageType>100</MessageType>\n\
    <ResponseCode>0</ResponseCode>\n\
  </Redirect>\n\
</WISPAccessGatewayParam>\n\
-->\n\
</HTML>",
           name, name, captive_login_url);

  return buf;
}
#endif

/* ****************************************** */

static char* make_referer(struct mg_connection* conn, char* buf, int bufsize) {
  snprintf(buf, bufsize, // "%s"
	   "%s%s%s%s",
	   // mg_get_header(conn, "Host") ? mg_get_header(conn, "Host") : (char*)"",
	   ntop->getPrefs()->get_http_prefix(), conn->request_info.uri,
	   conn->request_info.query_string ? "?" : "",
	   conn->request_info.query_string ? conn->request_info.query_string : "");
  
  return buf;
}

/* ****************************************** */

// Redirect user to the login form. In the cookie, store the original URL
// we came from, so that after the authorization we could redirect back.
static void redirect_to_login(struct mg_connection* conn,
                              const struct mg_request_info* request_info,
                              const char* referer, const char* reason) {
  char session_id[NTOP_SESSION_ID_LENGTH], session_key[32];
  char buf[128];
  char *referer_enc = NULL, *reason_enc = NULL;

#ifdef HAVE_NEDGE
  if (isCaptiveConnection(conn)) {
    char wispr_captive_data[1024];
    char url_buf[512];
    bool has_custom_informative_url = false;
    const char* redirect_addr =
        ntop->get_HTTPserver()->getCaptiveRedirectAddress();
    const char* captive_login_url =
        ntop->get_HTTPserver()->getCaptiveLoginAddress(
            url_buf, sizeof(url_buf), redirect_addr,
            &has_custom_informative_url);
    const char* wispr_data = ntop->get_HTTPserver()->getWisprCaptiveData(
        wispr_captive_data, sizeof(wispr_captive_data), captive_login_url);

#ifdef DEBUG_CAPTIVE_PORTAL
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "Redirect to login");
#endif

    if (ntop->getPrefs()->isInformativeCaptivePortalEnabled() &&
        has_custom_informative_url) {
      /* Custom Login URL for the Informative Captive portal
       * Set the captive portal as shown to allow the user to navigate
       * and reach the custom informative URL immediately */
      checkInformativeCaptive(conn, request_info);
    }

    mg_printf(conn,
              "HTTP/1.1 302 Found\r\n"
              "Server: ntopng %s (%s)\r\n"
              "Expires: 0\r\n"
              "Cache-Control: no-store, no-cache, must-revalidate\r\n"
              "Pragma: no-cache\r\n"
              "Content-Type: text/html; charset=UTF-8\r\n"
              "Content-Length: %u\r\n"
              "Location: %s%s%s\r\n\r\n%s",
              PACKAGE_VERSION, PACKAGE_MACHINE,
              (unsigned int)strlen(wispr_data), captive_login_url,
              referer ? (char*)"?referer=" : "",
              referer ? (referer_enc = Utils::urlEncode(referer)) : (char*)"",
              wispr_data);
    traceHTTP(conn, 302);
  } else
#endif
  {

#ifdef DEBUG
    ntop->getTrace()->traceEvent(
        TRACE_NORMAL, "[LOGIN] [Host: %s][URI: %s]",
        mg_get_header(conn, "Host") ? mg_get_header(conn, "Host") : (char*)"",
        request_info->uri);
#endif

    Utils::make_session_key(session_key, sizeof(session_key));
    mg_get_cookie(conn, session_key, session_id, sizeof(session_id));
    ntop->getTrace()->traceEvent(TRACE_INFO, "[HTTP] %s(%s)", __FUNCTION__,
                                 session_id);

    mg_printf(
        conn,
        "HTTP/1.1 302 Found\r\n"
        "Server: ntopng %s (%s)\r\n"
        "Set-Cookie: session=%s; HttpOnly; path=/; expires=Thu, 01-Jan-1970 "
        "00:00:01 GMT; max-age=0;%s\r\n"  // Session ID
#if 0
	      "Set-Cookie: user=; HttpOnly; path=/; expires=Thu, 01-Jan-1970 00:00:01 GMT; max-age=0;%s\r\n"
	      "Set-Cookie: password=; HttpOnly; path=/; expires=Thu, 01-Jan-1970 00:00:01 GMT; max-age=0;%s\r\n"
#endif
        "Location: %s%s%s%s%s%s%s%s\r\n\r\n",
        PACKAGE_VERSION, PACKAGE_MACHINE, session_id,
        get_secure_cookie_attributes(request_info),
#if 0
	      get_secure_cookie_attributes(request_info),
	      get_secure_cookie_attributes(request_info),
#endif
        ntop->getPrefs()->get_http_prefix(),
        Utils::getURL((char*)LOGIN_URL, buf, sizeof(buf)),
        (referer || reason) ? "?" : "", referer ? (char*)"referer=" : "",
        referer ? (referer_enc = Utils::urlEncode(referer)) : (char*)"",
        (referer && reason) ? "&" : "", reason ? (char*)"reason=" : "",
        reason ? (reason_enc = Utils::urlEncode(reason)) : (char*)"");

    traceHTTP(conn, 302);
  }

  if (referer_enc) free(referer_enc);
  if (reason_enc) free(reason_enc);
}

/* ****************************************** */

int redirect_to_error_page(struct mg_connection* conn,
                           const struct mg_request_info* request_info,
                           const char* i18n_message, char* script_path,
                           char* error_message) {
  char session_id[NTOP_SESSION_ID_LENGTH], decoded[512];
  char referer[255], session_key[32];
  char *referer_enc = NULL, *msg;
  const char* url = "/lua/http_status_code.lua";

  make_referer(conn, referer, sizeof(referer));
  Utils::make_session_key(session_key, sizeof(session_key));

  mg_get_cookie(conn, session_key, session_id, sizeof(session_id));
  ntop->getTrace()->traceEvent(TRACE_INFO, "[HTTP] %s(%s)", __FUNCTION__,
                               session_id);

  msg = error_message ? Utils::urlEncode(error_message) : NULL;

  if (msg) {
    url_decode(msg, strlen(msg), decoded, sizeof(decoded) - 1, 1);
  } else
    decoded[0] = '\0';

  mg_printf(
      conn,
      "HTTP/1.1 302 Found\r\n"
      "Server: ntopng %s (%s)\r\n"
      "Set-Cookie: session=%s; HttpOnly; path=/;%s\r\n"  // Session ID
      "Location: %s%s?message=%s%s%s&error_message=%s\r\n\r\n%s\n\r", /* FIX */
      PACKAGE_VERSION, PACKAGE_MACHINE, session_id,
      get_secure_cookie_attributes(request_info),
      ntop->getPrefs()->get_http_prefix(), url, i18n_message,
      (referer[0] != '\0') ? (char*)"&referer=" : (char*)"",
      (referer[0] != '\0') ? (referer_enc = Utils::urlEncode(referer))
                           : (char*)"",
      msg ? msg : "", decoded);

  traceHTTP(conn, 302);

  if (msg) free(msg);
  if (referer_enc) free(referer_enc);

  return (1);
}

/* ****************************************** */

static void redirect_to_password_change(
    struct mg_connection* conn, const struct mg_request_info* request_info) {
  char session_id[NTOP_SESSION_ID_LENGTH], buf[128];
  char referer[255], session_key[32];
  char* referer_enc = NULL;

  make_referer(conn, referer, sizeof(referer));
  Utils::make_session_key(session_key, sizeof(session_key));
  mg_get_cookie(conn, session_key, session_id, sizeof(session_id));
  ntop->getTrace()->traceEvent(TRACE_INFO, "[HTTP] %s(%s)", __FUNCTION__,
                               session_id);

  mg_printf(conn,
            "HTTP/1.1 302 Found\r\n"
            "Server: ntopng %s (%s)\r\n"
            "Set-Cookie: session=%s; HttpOnly; path=/;%s\r\n"  // Session ID
            "Location: %s%s%s%s\r\n\r\n",                      /* FIX */
            PACKAGE_VERSION, PACKAGE_MACHINE, session_id,
            get_secure_cookie_attributes(request_info),
            ntop->getPrefs()->get_http_prefix(),
            Utils::getURL((char*)CHANGE_PASSWORD_URL, buf, sizeof(buf)),
            (referer[0] != '\0') ? (char*)"?referer=" : (char*)"",
            (referer[0] != '\0') ? (referer_enc = Utils::urlEncode(referer))
                                 : (char*)"");

  traceHTTP(conn, 302);
  if (referer_enc) free(referer_enc);
}

/* ****************************************** */

// Redirect to the MFA verification page after successful password auth.
static void redirect_to_mfa(struct mg_connection* conn, const char* token) {
  char url[256];
  snprintf(url, sizeof(url), "%s%s?token=%s",
           ntop->getPrefs()->get_http_prefix(), MFA_VERIFY_URL, token);
  mg_printf(conn,
            "HTTP/1.1 302 Found\r\n"
            "Location: %s\r\n\r\n",
            url);
}

/* ****************************************** */

static void redirect_to_webauthn(struct mg_connection* conn, const char* token) {
  char url[256];
  snprintf(url, sizeof(url), "%s%s?token=%s",
           ntop->getPrefs()->get_http_prefix(), WEBAUTHN_VERIFY_URL, token);
  mg_printf(conn,
            "HTTP/1.1 302 Found\r\n"
            "Location: %s\r\n\r\n",
            url);
}

/* ****************************************** */

#ifdef NTOPNG_PRO
// Handler for /oidc_start — initiates the OIDC Authorization Code flow.
// Redirects the user to the IdP authorization endpoint.
static void oidc_start(struct mg_connection* conn,
                       const struct mg_request_info* request_info) {
  char referer[256] = {'\0'};
  char prompt[32]   = {'\0'};
  get_qsvar(request_info, "referer", referer, sizeof(referer));
  get_qsvar(request_info, "prompt",  prompt,  sizeof(prompt));

  OIDCAuthenticator* oidc = ntop->getOIDCAuthenticator();
  if (!oidc || !oidc->isEnabled()) {
    redirect_to_login(conn, request_info, NULL, NULL);
    return;
  }

  std::string auth_url =
      oidc->startAuthFlow(referer[0] ? referer : "/",
                          prompt[0]  ? prompt  : nullptr);
  if (auth_url.empty()) {
    ntop->getTrace()->traceEvent(TRACE_WARNING,
                                 "[OIDC] Failed to build authorization URL");
    redirect_to_login(conn, request_info, referer[0] ? referer : NULL,
                      "oidc-error");
    return;
  }

  /* No-cache ensures each click generates a fresh state/nonce even if the
   * browser has seen this URL before. */
  mg_printf(conn,
            "HTTP/1.1 302 Found\r\n"
            "Cache-Control: no-store, no-cache, must-revalidate\r\n"
            "Pragma: no-cache\r\n"
            "Location: %s\r\n\r\n",
            auth_url.c_str());
  traceHTTP(conn, 302);
}

/* ****************************************** */

// Handler for /oidc_callback — processes the IdP callback after user login.
// On success creates a session and redirects to the original referer.
static void oidc_callback(struct mg_connection* conn,
                           const struct mg_request_info* request_info,
                           char* username, char* group, bool* localuser) {
  char code[4096] = {'\0'}; /* Note: Microsoft codes can be 1-2 KB */
  char state[256] = {'\0'}, error[256] = {'\0'};
  get_qsvar(request_info, "code", code, sizeof(code));
  get_qsvar(request_info, "state", state, sizeof(state));
  get_qsvar(request_info, "error", error, sizeof(error));

  /* IdP may redirect back with an error instead of a code */
  if (error[0] != '\0') {
    ntop->getTrace()->traceEvent(TRACE_WARNING,
                                 "[OIDC] IdP returned error: %s", error);
    redirect_to_login(conn, request_info, NULL, "oidc-error");
    return;
  }

  if (!code[0] || !state[0]) {
    redirect_to_login(conn, request_info, NULL, "oidc-error");
    return;
  }

  OIDCAuthenticator* oidc = ntop->getOIDCAuthenticator();
  if (!oidc || !oidc->isEnabled()) {
    redirect_to_login(conn, request_info, NULL, NULL);
    return;
  }

  std::string out_username, out_group, referer;
  if (!oidc->handleCallback(code, state, out_username, out_group, referer)) {
    redirect_to_login(conn, request_info, NULL, "oidc-error");
    return;
  }

  strncpy(group, out_group.c_str(), NTOP_GROUP_MAXLEN - 1);
  group[NTOP_GROUP_MAXLEN - 1] = '\0';
  *localuser = false;

  set_session_cookie(conn, out_username.c_str(), group, false,
                     referer.c_str());
  strncpy(username, out_username.c_str(), NTOP_USERNAME_MAXLEN - 1);
  username[NTOP_USERNAME_MAXLEN - 1] = '\0';
}
#endif /* NTOPNG_PRO */

/* ****************************************** */

// A handler for the /authorize endpoint.
// Login page form sends user name and password to this endpoint.
static void authorize(struct mg_connection* conn,
                      const struct mg_request_info* request_info,
                      char* username, char* group, bool* localuser) {
  char user[NTOP_USERNAME_MAXLEN] = {'\0'}, password[129] = {'\0'},
       referer[256] = {'\0'};
  bool bad_user_pwd = false, redirect_to_change_pwd = false;

  if (!strcmp(request_info->request_method, "POST")) {
    char post_data[1024];
    int post_data_len = mg_read(conn, post_data, sizeof(post_data));
    if (post_data_len < 0) post_data_len = 0; /* Read error or timeout */

    mg_get_var(post_data, post_data_len, "user", user, sizeof(user));
    mg_get_var(post_data, post_data_len, "password", password,
               sizeof(password));
    mg_get_var(post_data, post_data_len, "referer", referer, sizeof(referer));
  } else {
    // Fetch user name and password.
    get_qsvar(request_info, "user", user, sizeof(user));
    get_qsvar(request_info, "password", password, sizeof(password));
    get_qsvar(request_info, "ref", referer, sizeof(referer));

    if (referer[0] == '\0') {
      /* Only the first num_headers entries are valid: the table is not
         NULL-terminated and may hold stale pointers from previous requests */
      const char* referer_hdr = mg_get_header(conn, "Referer");

      if (referer_hdr) snprintf(referer, sizeof(referer), "%s", referer_hdr);
    }
  }

  /* User names are lowercase, and so are the keys of whatever is stored for a
     user (second factor, allowed networks, interface, permissions, ...). The
     login page already sends the name in lowercase, but this must not depend
     on the client: an external authenticator (HTTP, LDAP, RADIUS) may ignore
     the case, and the login would then go on with a spelling for which
     nothing is stored */
  Utils::stringtolower(user);

  if (
#ifdef HAVE_NEDGE
      isCaptiveConnection(conn) || ntop->isCaptivePortalUser(user) ||
#endif
      (bad_user_pwd = (!ntop->checkGuiUserPassword(
           conn, user, password, group, localuser, &redirect_to_change_pwd)))) {
    // Authentication failure, redirect to login
    const char* reason = NULL;
    if (bad_user_pwd) reason = "wrong-credentials";
    redirect_to_login(conn, request_info, (referer[0] == '\0') ? NULL : referer,
                      reason);
    return;
  }

  /* Referer url must begin with '/' */
  if (referer[0] != '/') {
    snprintf(referer, sizeof(referer), "%s/",
             ntop->getPrefs()->get_http_prefix());
  }

  char token[33], challenge[64], session_id[64];
  bool webauthn_pending = false, mfa_pending = false;
  u_int session_duration = 0;
  int rc = 0;

  /* The password of a local user may have been changed (or the user deleted)
     after it has been checked above: check it again holding the lock held
     while the sessions and the pending logins of a user are invalidated, so
     that what is created here is either invalidated with them or not created */
  ntop->get_users_lock()->lock(__FILE__, __LINE__);

  if (*localuser && !ntop->checkLocalAuth(user, password, group))
    bad_user_pwd = true;
  else if (ntop->isWebAuthnEnabled(user) &&
           ntop->createWebAuthnPendingToken(user, group, *localuser, referer,
                                            token, sizeof(token), challenge,
                                            sizeof(challenge)))
    /* WebAuthn enabled for this user: preferred as second factor */
    webauthn_pending = true;
  else if (ntop->isTOTPEnabled(user) &&
           ntop->createMFAPendingToken(user, group, *localuser, referer, token,
                                       sizeof(token)))
    /* TOTP/MFA enabled for this user: require a second factor */
    mfa_pending = true;
  else if (ntop->isWebAuthnEnabled(user) || ntop->isTOTPEnabled(user))
    /* The pending token of the second factor could not be created (e.g. Redis
       error): the password alone is not enough, fail closed */
    rc = -1;
  else
    /* No second factor: normal login */
    rc = create_login_session(conn, user, group, *localuser, session_id,
                              sizeof(session_id), &session_duration);

  ntop->get_users_lock()->unlock(__FILE__, __LINE__);

  if (bad_user_pwd) {
    redirect_to_login(conn, request_info, referer, "wrong-credentials");
    return;
  } else if (webauthn_pending) {
    redirect_to_webauthn(conn, token);
    return;
  } else if (mfa_pending) {
    redirect_to_mfa(conn, token);
    return;
  }

  /* Send session cookie and set user for the new session */
  send_session_cookie(conn, rc, session_id, session_duration, referer);
  strncpy(username, user, NTOP_USERNAME_MAXLEN);
  username[NTOP_USERNAME_MAXLEN - 1] = '\0';
}

/* ****************************************** */

// A handler for the /mfa_authorize endpoint.
// MFA verification page POSTs the TOTP code to this endpoint.
static void mfa_authorize(struct mg_connection* conn,
                          const struct mg_request_info* request_info,
                          char* username, char* group, bool* localuser) {
  char token[64] = {'\0'}, code[16] = {'\0'};
  char user[NTOP_USERNAME_MAXLEN], referer[256];
  char grp[NTOP_GROUP_MAXLEN] = {0};
  bool got_token = false, lu = false;

  if (!strcmp(request_info->request_method, "POST")) {
    char post_data[512];
    int post_data_len = mg_read(conn, post_data, sizeof(post_data));
    if (post_data_len < 0) post_data_len = 0; /* Read error or timeout */
    mg_get_var(post_data, post_data_len, "token", token, sizeof(token));
    mg_get_var(post_data, post_data_len, "totp_code", code, sizeof(code));
  } else {
    get_qsvar(request_info, "token", token, sizeof(token));
    get_qsvar(request_info, "totp_code", code, sizeof(code));
  }

  /* Look up the pending token to get the username, the group and the kind of
     user (local or not) established by the password check, and the referer */
  if (token[0] != '\0' && ntop->getMFAPendingToken(token, user, sizeof(user),
                                                   grp, sizeof(grp), &lu,
                                                   referer, sizeof(referer))) {
    got_token = true;
  }

  if (got_token && ntop->isTOTPLocked(user)) {
    /* Too many wrong codes: drop the pending token and send the client back
       to the login page. Not traced as a failed login, so that a locked-out
       client can't flood the failed-login alerts */
    ntop->deleteMFAPendingToken(token);
    mg_printf(conn,
              "HTTP/1.1 302 Found\r\nLocation: %s/lua/login.lua?reason=mfa-locked"
              "\r\n\r\n",
              ntop->getPrefs()->get_http_prefix());
    return;
  }

  if (!got_token || !ntop->validateTOTPCode(user, code)) {
    /* Invalid or expired token / wrong code */
    char url[256];
    if (got_token) {
      HTTPserver::traceLogin(user, NULL, false);

      if (ntop->isTOTPLocked(user)) {
        /* This was the last allowed attempt */
        ntop->deleteMFAPendingToken(token);
        snprintf(url, sizeof(url), "%s/lua/login.lua?reason=mfa-locked",
                 ntop->getPrefs()->get_http_prefix());
      } else
        snprintf(url, sizeof(url), "%s%s?token=%s&reason=wrong-code",
                 ntop->getPrefs()->get_http_prefix(), MFA_VERIFY_URL, token);
    } else {
      snprintf(url, sizeof(url), "%s/lua/login.lua?reason=session-expired",
               ntop->getPrefs()->get_http_prefix());
    }
    mg_printf(conn, "HTTP/1.1 302 Found\r\nLocation: %s\r\n\r\n", url);
    return;
  }

  /* Create the session with the group the user has been authenticated with
     (not with the one of the local user with the same name, if any) */
  strncpy(group, grp, NTOP_GROUP_MAXLEN - 1);
  group[NTOP_GROUP_MAXLEN - 1] = '\0';
  *localuser = lu;

  if (referer[0] != '/')
    snprintf(referer, sizeof(referer), "%s/", ntop->getPrefs()->get_http_prefix());

  /* Token is valid and TOTP code is correct: consume the token and create the
     session holding the users lock, unless the token has been invalidated
     (e.g. password change) in the meantime */
  {
    char session_id[64], cur_user[NTOP_USERNAME_MAXLEN], cur_grp[NTOP_GROUP_MAXLEN],
        cur_referer[256];
    u_int session_duration = 0;
    bool cur_lu;
    int rc = -1;

    ntop->get_users_lock()->lock(__FILE__, __LINE__);
    if (ntop->getMFAPendingToken(token, cur_user, sizeof(cur_user), cur_grp,
                                 sizeof(cur_grp), &cur_lu, cur_referer,
                                 sizeof(cur_referer))) {
      ntop->deleteMFAPendingToken(token);
      rc = create_login_session(conn, user, group, *localuser, session_id,
                                sizeof(session_id), &session_duration);
    }
    ntop->get_users_lock()->unlock(__FILE__, __LINE__);

    if (rc < 0) {
      mg_printf(conn, "HTTP/1.1 302 Found\r\nLocation: %s/lua/login.lua?reason=session-expired\r\n\r\n",
                ntop->getPrefs()->get_http_prefix());
      return;
    }

    send_session_cookie(conn, rc, session_id, session_duration, referer);
  }
  strncpy(username, user, NTOP_USERNAME_MAXLEN);
  username[NTOP_USERNAME_MAXLEN - 1] = '\0';
}

/* ****************************************** */

static void webauthn_authorize(struct mg_connection* conn,
                                const struct mg_request_info* request_info,
                                char* username, char* group, bool* localuser) {
  char token[64] = {'\0'};
  char cred_id[1024] = {'\0'};
  char cdj_b64[16384] = {'\0'};
  char ad_b64[4096] = {'\0'};
  char sig_b64[2048] = {'\0'};

  if (!strcmp(request_info->request_method, "POST")) {
    char post_data[32768];
    int post_data_len = mg_read(conn, post_data, sizeof(post_data) - 1);
    if (post_data_len < 0) post_data_len = 0; /* Read error or timeout */
    post_data[post_data_len] = '\0';
    mg_get_var(post_data, post_data_len, "token",       token,   sizeof(token));
    mg_get_var(post_data, post_data_len, "cred_id",     cred_id, sizeof(cred_id));
    mg_get_var(post_data, post_data_len, "client_data", cdj_b64, sizeof(cdj_b64));
    mg_get_var(post_data, post_data_len, "auth_data",   ad_b64,  sizeof(ad_b64));
    mg_get_var(post_data, post_data_len, "signature",   sig_b64, sizeof(sig_b64));
  }

  char user[NTOP_USERNAME_MAXLEN] = {'\0'}, referer[256] = {'\0'},
       challenge[128] = {'\0'}, grp[NTOP_GROUP_MAXLEN] = {0};
  bool got_token = false, lu = false;
  if (token[0] != '\0' &&
      ntop->getWebAuthnPendingToken(token, user, sizeof(user),
                                    grp, sizeof(grp), &lu,
                                    referer, sizeof(referer),
                                    challenge, sizeof(challenge))) {
    got_token = true;
  }

  if (!got_token) {
    char url[256];
    snprintf(url, sizeof(url), "%s/lua/login.lua?reason=session-expired",
             ntop->getPrefs()->get_http_prefix());
    mg_printf(conn, "HTTP/1.1 302 Found\r\nLocation: %s\r\n\r\n", url);
    return;
  }

  /* Origin from the request. NOTE: the Host header is set by whoever delivers
     the assertion, so verifyWebAuthnAssertion() also checks the origin the
     credential has been registered from */
  char origin[256], rp_id[256];
  HTTPserver::getWebAuthnOrigin(conn, origin, sizeof(origin), rp_id,
                                sizeof(rp_id));

  if (!ntop->verifyWebAuthnAssertion(user, cred_id, cdj_b64, ad_b64,
                                      sig_b64, challenge, origin, rp_id)) {
    char url[256];
    snprintf(url, sizeof(url), "%s%s?token=%s&reason=invalid-key",
             ntop->getPrefs()->get_http_prefix(), WEBAUTHN_VERIFY_URL, token);
    mg_printf(conn, "HTTP/1.1 302 Found\r\nLocation: %s\r\n\r\n", url);
    return;
  }

  /* As in mfa_authorize(): group and kind of user from the password check */
  strncpy(group, grp, NTOP_GROUP_MAXLEN - 1);
  group[NTOP_GROUP_MAXLEN - 1] = '\0';
  *localuser = lu;
  if (referer[0] != '/')
    snprintf(referer, sizeof(referer), "%s/", ntop->getPrefs()->get_http_prefix());

  /* As in mfa_authorize(): consume the token and create the session holding
     the users lock, unless the token has been invalidated in the meantime */
  {
    char session_id[64], cur_user[NTOP_USERNAME_MAXLEN], cur_grp[NTOP_GROUP_MAXLEN],
        cur_referer[256], cur_challenge[128];
    u_int session_duration = 0;
    bool cur_lu;
    int rc = -1;

    ntop->get_users_lock()->lock(__FILE__, __LINE__);
    if (ntop->getWebAuthnPendingToken(token, cur_user, sizeof(cur_user), cur_grp,
                                      sizeof(cur_grp), &cur_lu, cur_referer,
                                      sizeof(cur_referer), cur_challenge,
                                      sizeof(cur_challenge))) {
      ntop->deleteWebAuthnPendingToken(token);
      rc = create_login_session(conn, user, group, *localuser, session_id,
                                sizeof(session_id), &session_duration);
    }
    ntop->get_users_lock()->unlock(__FILE__, __LINE__);

    if (rc < 0) {
      mg_printf(conn, "HTTP/1.1 302 Found\r\nLocation: %s/lua/login.lua?reason=session-expired\r\n\r\n",
                ntop->getPrefs()->get_http_prefix());
      return;
    }

    send_session_cookie(conn, rc, session_id, session_duration, referer);
  }
  strncpy(username, user, NTOP_USERNAME_MAXLEN);
  username[NTOP_USERNAME_MAXLEN - 1] = '\0';
}

/* ****************************************** */

/*
  getAuthorizedUser() runs as soon as the headers are received, whereas the
  body of a POST is read later, for as long as the client takes to send it:
  check again that the session, token or password has not been revoked in the
  meantime (logout, password change, user deletion) before running the script.
  Redirects to the login page and returns false when it has been revoked.
*/
bool HTTPserver::isStillAuthorized(struct mg_connection* conn,
                                   const struct mg_request_info* request_info,
                                   const char* user, const char* group,
                                   const char* csrf, bool localuser) {
  if (isAuthorizationValid(conn, request_info, user, group, csrf, localuser))
    return (true);

  ntop->getTrace()->traceEvent(TRACE_INFO,
                               "[HTTP] User %s is no longer authorized [URI: %s]",
                               user, request_info->uri);
  redirect_to_login(conn, request_info, NULL, NULL);

  return (false);
}

/* ****************************************** */

/* The check of isStillAuthorized(), with no answer sent */
bool HTTPserver::isAuthorizationValid(struct mg_connection* conn,
                                      const struct mg_request_info* request_info,
                                      const char* user, const char* group,
                                      const char* csrf, bool localuser) {
  char cur_user[NTOP_USERNAME_MAXLEN], cur_group[NTOP_GROUP_MAXLEN];
  char cur_csrf[NTOP_CSRF_TOKEN_LENGTH];
  bool cur_localuser;

  /* Nothing to revoke: no user or URIs served without authentication */
  if ((user[0] == '\0') || isWhitelistedURI(request_info->uri)) return (true);

  /* The password of an external user (RADIUS, LDAP, HTTP) is not checked
     twice: it can be a one-time password and it costs a remote query */
  if (!localuser && (strcmp(csrf, NTOP_CSRF_TOKEN_NO_SESSION) == 0))
    return (true);

#ifdef HAVE_NEDGE
  /* The captive portal credentials are in the body, already read */
  if (strcmp(request_info->uri, AUTHORIZE_CAPTIVE_LUA_URL) == 0) return (true);
#endif

  if (getAuthorizedUser(conn, request_info, cur_user, sizeof(cur_user),
                        cur_group, cur_csrf, &cur_localuser) &&
      (strcmp(cur_user, user) == 0) && (strcmp(cur_group, group) == 0) &&
      (strcmp(cur_csrf, csrf) == 0))
    return (true);

  return (false);
}

/* ****************************************** */

// Used to retrieve a session cookie for third-party users via REST API
// Note: there is no connection directly tied to this request (out of bound)
bool HTTPserver::authorize_noconn(char* username, char* session_id,
                                  u_int session_id_size,
                                  u_int session_duration) {
  char group[NTOP_GROUP_MAXLEN] = {0};

  /* Note: we are not checking the user password as the admin
   * or the same (authenticated) user is generating the session */
  if (ntop->existsUserLocal(username)) {
    strncpy(group, NTOP_UNKNOWN_GROUP, NTOP_GROUP_MAXLEN - 1);
    group[NTOP_GROUP_MAXLEN - 1] = '\0';
    ntop->getUserGroupLocal(username, group);

    return (create_session(username, group, true, session_id, session_id_size,
                           session_duration));
  }

  return (false);
}

/* ****************************************** */

bool HTTPserver::create_api_token(const char* username, char* api_token,
                                  u_int api_token_size) {
  /* Note: we are not checking the user password as the admin
   * or the same (authenticated) user is generating the session */

  /* Use the same random generator used for the sessions */
  generate_session_id(api_token, username, NULL);

  /* Revoke the old token (if any) and set the new one */
  return (ntop->addUserAPIToken(username, api_token));
}

/* ****************************************** */

static void uri_encode(const char* src, char* dst, u_int dst_len) {
  u_int i = 0, j = 0;

  memset(dst, 0, dst_len);

  while (src[i] != '\0') {
    if (src[i] == '<') {
      dst[j++] = '&';
      if (j == (dst_len - 1)) break;
      dst[j++] = 'l';
      if (j == (dst_len - 1)) break;
      dst[j++] = 't';
      if (j == (dst_len - 1)) break;
      dst[j++] = ';';
      if (j == (dst_len - 1)) break;
    } else if (src[i] == '>') {
      dst[j++] = '&';
      if (j == (dst_len - 1)) break;
      dst[j++] = 'g';
      if (j == (dst_len - 1)) break;
      dst[j++] = 't';
      if (j == (dst_len - 1)) break;
      dst[j++] = ';';
      if (j == (dst_len - 1)) break;
    } else {
      dst[j++] = src[i];
      if (j == (dst_len - 1)) break;
    }

    i++;
  }
}

/* ****************************************** */

static int handle_lua_request(struct mg_connection* conn) {
  struct mg_request_info* request_info =
      (struct mg_request_info*)mg_get_request_info(conn);
  char *crlf, *original_uri = NULL, tmp_uri[256];
  u_int len;
  char username[NTOP_USERNAME_MAXLEN] = {0};
  char group[NTOP_GROUP_MAXLEN] = {0};
  char csrf[NTOP_CSRF_TOKEN_LENGTH] = {0};
  bool localuser = false;
  char* referer = (char*)mg_get_header(conn, "Referer");
  u_int8_t whitelisted;
  u_int8_t authorized = 0;

  strncpy(group, NTOP_UNKNOWN_GROUP, NTOP_GROUP_MAXLEN - 1);
  group[NTOP_GROUP_MAXLEN - 1] = '\0';

  if (referer == NULL) referer = (char*)"";

  if ((crlf = strstr(request_info->uri, "\r\n")))
    *crlf = '\0'; /* Prevents HTTP splitting attacks */

  len = (u_int)strlen(request_info->uri);

#ifdef HAVE_NEDGE
  if (!ntop->getPro()->has_valid_license()) {
    if (!ntop->getGlobals()->isShutdown()) {
      ntop->getTrace()->traceEvent(TRACE_NORMAL,
                                   "License expired, shutting down...");
      ntop->getGlobals()->shutdown();
      ntop->shutdownAll();
    }
  }
#endif

#ifdef DEBUG
  ntop->getTrace()->traceEvent(
      TRACE_NORMAL, "HTTP Request [Host: %s][URI: %s][Query: %s][Referer: %s]",
      mg_get_header(conn, "Host") ? mg_get_header(conn, "Host") : (char*)"",
      request_info->uri,
      request_info->query_string ? request_info->query_string : "",
      (char*)mg_get_header(conn, "Referer"));
#endif

  if ((ntop->getRedis() == NULL /* Starting up... */) ||
      (ntop->get_HTTPserver() == NULL) ||
      (!ntop->get_HTTPserver()->accepts_requests())) {
    return send_starting_up_page(conn);
  }

#ifndef HAVE_NEDGE
  if (ntop->get_HTTPserver()->is_ssl_enabled() && (!request_info->is_ssl) &&
      isRootURL(request_info->uri)) {
    redirect_to_ssl(conn, request_info);
    return (1);
  } else
#endif
      if (strcmp(request_info->uri, HOTSPOT_DETECT_URL) == 0) {
    mg_printf(
        conn,
        "HTTP/1.1 302 Found\r\n"
        "Server: ntopng %s (%s)\r\n"
        "Expires: 0\r\n"
        "Cache-Control: no-store, no-cache, must-revalidate\t\n"
        "Pragma: no-cache\r\n"
        "Location: http://%s%s%s%s\r\n\r\n",
        PACKAGE_VERSION, PACKAGE_MACHINE,
        mg_get_header(conn, "Host") ? mg_get_header(conn, "Host") : (char*)"",
        HOTSPOT_DETECT_LUA_URL, request_info->query_string ? "?" : "",
        request_info->query_string ? request_info->query_string : "");
    traceHTTP(conn, 302);
    return (1);
  } else if (strncmp(request_info->uri, NTOPNG_DATASOURCE_URL, 13) == 0) {
    char* ds_hash = &request_info->uri[13];
    char rsp[1024];
    int rc = ntop->getRedis()->hashGet(NTOPNG_DATASOURCE_KEY, ds_hash, rsp,
                                       sizeof(rsp));

    if (rc == 0) {
      json_object* j = json_tokener_parse(rsp);

      if (j) {
        /*  {"scope":"private","alias":"luca2","origin":"main.lua","data_retention":1,"hash":"543c484ea2af859a9157480cea8b5903"}
         */
        json_object *jscope, *jorigin;
        const char *scope = NULL, *origin = NULL;

        if (json_object_object_get_ex(j, "scope", &jscope))
          scope = json_object_get_string(jscope);

        if (json_object_object_get_ex(j, "origin", &jorigin))
          origin = json_object_get_string(jorigin);

        if (scope != NULL && strcmp(scope, "public") != 0) {
          /* This is a private URL and it needs authentication */
          authorized =
              getAuthorizedUser(conn, request_info, username, sizeof(username),
                                group, csrf, &localuser);

          if (!authorized) {
            char referer[255];

            redirect_to_login(conn, request_info,
                              make_referer(conn, referer, sizeof(referer)),
                              NULL);
            json_object_put(j);
            return (1); /* Handled */
          }
        } else
          authorized = 1;

        if (origin != NULL) {
          original_uri = request_info->uri;
          snprintf(tmp_uri, sizeof(tmp_uri), "/lua/datasources/%s", origin);
        }

        json_object_put(j);
      }
    }
  } else if (strncmp(request_info->uri, NTOPNG_WIDGET_URL, 9) == 0) {
    char* ds_hash = &request_info->uri[9];
    char rsp[1024];
    int rc =
        ntop->getRedis()->hashGet(NTOPNG_WIDGET_KEY, ds_hash, rsp, sizeof(rsp));

    if (rc == 0) {
      json_object* j = json_tokener_parse(rsp);

      if (j) {
        /*  {"scope":"private","alias":"luca2","origin":"main.lua","data_retention":1,"hash":"543c484ea2af859a9157480cea8b5903"}
         */
        json_object* jorigin;
        const char* origin = NULL;

        if (json_object_object_get_ex(j, "origin", &jorigin))
          origin = json_object_get_string(jorigin);

#if 0
	const char *scope  = json_object_get_string(json_object_object_get(j, "scope"));
	if(strcmp(scope, "public") != 0) {
	  /* This is a private URL and it needs authentication */
	  authorized = getAuthorizedUser(conn, request_info, username, sizeof(username), group, csrf, &localuser);

	  if(!authorized) {
	    char referer[255];

	    redirect_to_login(conn, request_info, make_referer(conn, referer, sizeof(referer)), NULL);
	    json_object_put(j);
	    return(1); /* Handled */
	  }
	} else {
        authorized = 1;
	}
#endif

        if (origin != NULL) {
          original_uri = request_info->uri;
          snprintf(tmp_uri, sizeof(tmp_uri), "/lua/widgets/%s", origin);
        }

        json_object_put(j);
      }
    }
  }

#if 0
 else if(!strcmp(request_info->uri, KINDLE_WIFISTUB_URL)) {
    mg_printf(conn, "HTTP/1.1 302 Found\r\n"
	      "Server: ntopng %s (%s)\r\n"
	      "Expires: 0\r\n"
	      "Cache-Control: no-store, no-cache, must-revalidate\t\n"
	      "Pragma: no-cache\r\n"
	      "Referer: %s\r\n"
	      "Location: http://%s:%u%s%s%s\r\n\r\n",
	      PACKAGE_VERSION, PACKAGE_MACHINE,
	      request_info->uri,
	      mg_get_header(conn, "Host") ? mg_get_header(conn, "Host") : (char*)"",
	      CAPTIVE_PORTAL_PORT,
	      ntop->getPrefs()->getCaptivePortalUrl(),
	      request_info->query_string ? "?" : "",
	      request_info->query_string ? request_info->query_string : "");

    traceHTTP(conn, 302);
    return(1);
  }
#endif

  whitelisted = isWhitelistedURI(request_info->uri);

  if (!isStaticResourceUrl(request_info, len) && !authorized) {
    /* Add support for CORS
     * https://javascript.info/fetch-crossorigin#step-1-preflight-request */
    if (!strcmp(request_info->request_method, "OPTIONS")) {
      const char* req_method;

      if ((req_method = mg_get_header(conn, "Access-Control-Request-Method")) !=
          NULL) {
        const char* req_headers;

        if ((strcmp(req_method, "GET") == 0) &&
            (req_headers =
                 mg_get_header(conn, "Access-Control-Request-Headers"))) {
          const char* origin = mg_get_header(conn, "Origin");

          mg_printf(conn,
                    "HTTP/1.1 200 OK\r\n"
                    "Server: ntopng %s (%s)\r\n"
                    "Access-Control-Allow-Origin: %s\r\n"
                    "Access-Control-Allow-Methods: %s\r\n"
                    "Access-Control-Allow-Headers: %s\r\n"
                    "Access-Control-Max-Age: 3600\r\n"
                    "\r\n",
                    PACKAGE_VERSION, PACKAGE_MACHINE, origin ? origin : "*",
                    req_method, req_headers);

          traceHTTP(conn, 200);
          return (1); /* Handled */
        }
      }
    }

    /* Only check authorized for non-static resources */
    authorized = getAuthorizedUser(conn, request_info, username,
                                   sizeof(username), group, csrf, &localuser);

    /* Whitelisted URIs are served anyway: a rejected login (e.g. wrong
       Basic credentials) must not leave its username behind as the
       identity of the request */
    if (!authorized) username[0] = '\0', group[0] = '\0';

    /* Make sure there are existing interfaces for username. */
    if (!ntop->checkUserInterfaces(username)) {
      char session_id[NTOP_SESSION_ID_LENGTH], session_key[32];

      Utils::make_session_key(session_key, sizeof(session_key));
      mg_get_cookie(conn, session_key, session_id, sizeof(session_id));

      ntop->getTrace()->traceEvent(
          TRACE_WARNING,
          "[HTTP] user %s cannot login due to non-existent allowed_interface",
          username);

      // send error and expire session cookie
      mg_printf(
          conn,
          "HTTP/1.1 403 Forbidden\r\n"
          "Server: ntopng %s (%s)\r\n"
          "Content-Type: text/html\r\n"
          "Set-Cookie: session=%s; HttpOnly; path=/; expires=Thu, 01-Jan-1970 "
          "00:00:01 GMT; max-age=0;%s\r\n"  // Session ID
          "Connection: close\r\n"
          "\r\n\r\n%s",
          PACKAGE_VERSION, PACKAGE_MACHINE, session_id,
          get_secure_cookie_attributes(request_info), ACCESS_DENIED_INTERFACES);

      traceHTTP(conn, 403);
      return (1);
    }

    if ((!whitelisted) && (!authorized)) {
      if (strcmp(request_info->uri, INTERFACE_DATA_URL) == 0) {
        // avoid sending login redirect to allow js itself to redirect the user
        return (send_error(conn, 403 /* Forbidden */, request_info->uri,
                           "Login Required"));
      } else {
        char referer[255];

        redirect_to_login(conn, request_info,
                          make_referer(conn, referer, sizeof(referer)), NULL);
        return (1);
      }
    } else if ((strcmp(request_info->uri, CHANGE_PASSWORD_URL) != 0) &&
               (strcmp(request_info->uri, LOGOUT_URL) != 0) &&
               (strcmp(request_info->uri, LOCALE_URL) != 0) && authorized &&
               ntop->mustChangePassword(username)) {
      redirect_to_password_change(conn, request_info);
      return (1);
    } else if (strcmp(request_info->uri, AUTHORIZE_URL) == 0) {
      authorize(conn, request_info, username, group, &localuser);
      return (1);
    } else if (strcmp(request_info->uri, MFA_AUTHORIZE_URL) == 0) {
      mfa_authorize(conn, request_info, username, group, &localuser);
      return (1);
    } else if (strcmp(request_info->uri, WEBAUTHN_AUTHORIZE_URL) == 0) {
      webauthn_authorize(conn, request_info, username, group, &localuser);
      return (1);
#ifdef NTOPNG_PRO
    } else if (strcmp(request_info->uri, OIDC_START_URL) == 0) {
      oidc_start(conn, request_info);
      return (1);
    } else if (strcmp(request_info->uri, OIDC_CALLBACK_URL) == 0) {
      oidc_callback(conn, request_info, username, group, &localuser);
      return (1);
#endif /* NTOPNG_PRO */
    }
  }

#ifdef DEBUG
  ntop->getTrace()->traceEvent(TRACE_WARNING, "Username = %s", username);
#endif

  if (original_uri) {
    request_info->uri = tmp_uri;
  }

  if (strstr(request_info->uri, "//") || strstr(request_info->uri, "&&") ||
      strstr(request_info->uri, "??") || strstr(request_info->uri, "..") ||
      strstr(request_info->uri, "\r") || strstr(request_info->uri, "\n")) {
    char buf[64];

    ntop->getTrace()->traceEvent(
        TRACE_WARNING, "[HTTP] [%s][%s:%u] The URL %s is invalid/dangerous",
        username,
        Utils::intoaV4((unsigned int)request_info->remote_ip, buf, sizeof(buf)),
        request_info->remote_port, request_info->uri);
    if (original_uri) request_info->uri = original_uri;
    return (
        redirect_to_error_page(conn, request_info, "bad_request", NULL, NULL));
  }

  if ((strncmp(request_info->uri, "/lua/", 5) == 0) ||
      (strncmp(request_info->uri, "/scripts/", 9) == 0) ||
      (strcmp(request_info->uri, "/") == 0)) {
    /* Lua Script */
    char path[300] = {0}, uri[2048];
    struct stat buf;
    bool found;

    if (strstr(request_info->uri, "/lua/pro") &&
#ifdef HAVE_NEDGE
        !ntop->getPro()->is_nedge_pro_edition()
#elif defined(NTOPNG_PRO)
        !ntop->getPro()->is_pro_edition()
#else
        true
#endif
    ) {
      if (original_uri) request_info->uri = original_uri;
      return (
          redirect_to_error_page(conn, request_info, "pro_only", NULL, NULL));
    }

    if (strstr(request_info->uri, "/lua/pro/enterprise") &&
#ifdef HAVE_NEDGE
        !ntop->getPro()->is_nedge_enterprise_edition()
#elif defined(NTOPNG_PRO)
        !ntop->getPro()->is_enterprise_m_edition()
#else
        true
#endif
    ) {
      if (original_uri) request_info->uri = original_uri;
      return (redirect_to_error_page(conn, request_info, "enterprise_only",
                                     NULL, NULL));
    }

#ifdef HAVE_NEDGE
    if ((!whitelisted) && isCaptiveConnection(conn) &&
        (!isCaptiveURL(request_info->uri))) {
      redirect_to_login(conn, request_info,
                        (referer[0] == '\0') ? NULL : referer, NULL);
      if (original_uri) request_info->uri = original_uri;
      return (0);
    } else
#endif
    {
      if (strncmp(request_info->uri, "/scripts/", 9) == 0)
        /* TODO: change the path name from scripts to something else, scripts is
         * already used */
        snprintf(path, sizeof(path), "%s/scripts/%s", ntop->get_scripts_dir(),
                 request_info->uri + 9);
      else {
        char* default_landing_page;

        if (ntop->getPrefs()->getHttpIndexPage())
          default_landing_page = ntop->getPrefs()->getHttpIndexPage();
        else
          default_landing_page = (char*)INDEX_URL;

        snprintf(
            path, sizeof(path), "%s%s%s", httpserver->get_scripts_dir(),
            Utils::getURL(len == 1 ? default_landing_page : request_info->uri,
                          uri, sizeof(uri)),
            len > 1 && request_info->uri[len - 1] == '/' ? (char*)"index.lua"
                                                         : (char*)"");
      }

      if (strlen(path) > 4 && strncmp(&path[strlen(path) - 4], ".lua", 4))
        snprintf(&path[strlen(path)], sizeof(path) - strlen(path) - 1, "%s",
                 (char*)".lua");

      ntop->fixPath(path);

      /*
         Check if the file exists, and if the strlen of path is less than the
         actual number of chars it can contain.

         Check on the strlen prevents limited autentication bypass, e.g.,

         curl
         "http://localhost:3001/lua//.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2f.%2fdo_export_data.lua.css?ifid=0&mode=all"

         That yields a path of:

         04/Mar/2021 17:42:40 [HTTPserver.cpp:1278] [PATH]
         [/home/simone/ntopng/scripts/lua/././././././././././././././././././././././././././././././././././././././././././././././././././././././././././././././././././././././././././././././././././././././././././././././././././././././do_export_data.lua][254]

         That is valid and thus processed, causing limited auth bypass. Note
         that this attack is ineffective for:

         1. Admin pages that checks for isAdministrator() - indeed, no session
         is used so no admin user is associated to the session
         2. Pages that modify the status of ntopng that require a valid CSRF
         token.

         Auth bypass is only for non-admin pages that don't modify ntopng
         status.
       */

      if (strlen(path) < sizeof(path) - 1 &&
          (stat(path, &buf) == 0 && S_ISREG(buf.st_mode)))
        found = true;
      else
        found = false;
    }

    if (found) {
      LuaEngine* l;

      ntop->getTrace()->traceEvent(TRACE_INFO, "[HTTP] %s [%s]",
                                   request_info->uri, path);

      try {
        l = new LuaEngine();
      } catch (std::bad_alloc& ba) {
        ntop->getTrace()->traceEvent(TRACE_ERROR,
                                     "[HTTP] Unable to start Lua interpreter.");
        if (original_uri) request_info->uri = original_uri;
        return (send_error(conn, 500 /* Internal server error */,
                           "Internal server error", "%s",
                           "Unable to start Lua interpreter."));
      }

      bool attack_attempt;

      // NOTE: username is stored into the engine context, so we must guarantee
      // that LuaEngine is destroyed after username goes out of context! Indeeed
      // we delete LuaEngine below.
      l->handle_script_request(conn, request_info, path, &attack_attempt,
                               username, group, csrf, localuser);

      if (attack_attempt) {
        char buf[32];

        ntop->getTrace()->traceEvent(
            TRACE_WARNING, "[HTTP] Potential attack from %s on %s",
            Utils::intoaV4((unsigned int)conn->request_info.remote_ip, buf,
                           sizeof(buf)),
            request_info->uri);
      }

      delete l;
      if (original_uri) request_info->uri = original_uri;

      traceHTTP(conn, 200);
      return (1); /* Handled */
    }

    if (original_uri) request_info->uri = original_uri;
    uri_encode(request_info->uri, uri, sizeof(uri) - 1);

    return (
        redirect_to_error_page(conn, request_info, "not_found", NULL, NULL));
  } else {
    /* Prevent short URI, .inc files or the TLS certificate to be served */
    u_int ext_len = len;

    while ((ext_len > 0) && ((request_info->uri[ext_len - 1] == '.') ||
                             (request_info->uri[ext_len - 1] == ' ')))
      ext_len--;

    if ((ext_len < 4) || (strchr(request_info->uri, ':') != NULL) ||
        (strncasecmp(&request_info->uri[ext_len - 4], ".inc", 4) == 0) ||
        (strncasecmp(&request_info->uri[ext_len - 4], ".pem", 4) == 0) ||
        isSSLCertDirUrl(request_info->uri)) {
      return (redirect_to_error_page(conn, request_info, "forbidden", NULL, NULL));
    } else {
      char path[MAX_PATH + 8];
      struct stat s;
      int path_len =
          snprintf(path, sizeof(path), "%s%s",
                   ntop->get_HTTPserver()->get_docs_dir(), request_info->uri);

      /*
         Mongoose serves the file named by the document root followed by the
         URI, truncated to its own buffer. Refuse a name that does not fit (as
         done above for Lua scripts), or the file served would not be the one
         whose extension has been checked here and in isStaticResourceUrl(),
         e.g. /././[...]/./ssl/ntopng-cert.pem.js served, without login, as
         ssl/ntopng-cert.pem
       */
      if ((path_len < 0) || (path_len >= (int)sizeof(path))) {
        return (redirect_to_error_page(conn, request_info, "bad_request", NULL,
                                       NULL));
      }

      if (stat(path, &s) == 0) {
        ntop->setLastModifiedStaticFileEpoch((u_int32_t)s.st_mtime);

#if 0
	ntop->getTrace()->traceEvent(TRACE_NORMAL, "[HTTP] Serving file %s [%u]",
				     path,
				     ntop->getLastModifiedStaticFileEpoch());
#endif
      }

      ntop->getTrace()->traceEvent(TRACE_INFO, "[HTTP] Serving file %s", path);
      request_info->query_string = ""; /* Discard things like ?v=4.4.0 */
      return (0); /* This is a static document so let mongoose handle it */
    }
  }
}

/* ****************************************** */

static int handle_http_message(const struct mg_connection* conn,
                               const char* message) {
  ntop->getTrace()->traceEvent(TRACE_ERROR, "[HTTP] %s", message);
  return 1;
}

/* ****************************************** */

bool HTTPserver::check_ssl_cert(char* ssl_cert_path, size_t ssl_cert_path_len) {
  struct stat s;
  int stat_rc;

  ssl_cert_path[0] = '\0';

  snprintf(ssl_cert_path, ssl_cert_path_len, "%s/ssl/%s", docs_dir,
           CONST_HTTPS_CERT_NAME);

  stat_rc = stat(ssl_cert_path, &s);

  if (stat_rc == 0) {
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "Found TLS certificate %s",
                                 ssl_cert_path);
    return true;
  }

  ntop->getTrace()->traceEvent(TRACE_NORMAL,
                               "HTTPS Disabled: missing TLS certificate %s",
                               ssl_cert_path);
  ntop->getTrace()->traceEvent(
      TRACE_NORMAL,
      "Please read https://www.ntop.org/guides/ntopng/advanced_features/ssl.html "
      "if you want to enable TLS.");

  return false;
}

/* ****************************************** */

void HTTPserver::parseACL(std::string& acl) {
  char *net, *net_ctx, *slash, *sign, *acl_key, *end;
  u_int32_t mask, bits, num = 0;
  bool invalid_rule = false;
  struct in_addr ipaddr;
  const char* comma = ",";
  std::vector<std::pair<u_int32_t, std::string> > rules;

  acl.clear();

  /* Read the whole list regardless of its length: with a fixed-size buffer
     the rules that do not fit are silently not enforced, and a rule whose
     mask is cut (e.g. /24 -> /2) is enforced as a much larger network */
  acl_key =
      ntop->getRedis()->getWithAlloc((char*)HTTP_ACL_MANAGEMENT_PORT, true);

  if ((acl_key == NULL) || (acl_key[0] == '\0'))
    acl = "+0.0.0.0/0";
  else {
    for (net = strtok_r(acl_key, comma, &net_ctx); net;
         net = strtok_r(NULL, comma, &net_ctx)) {
      char rule_txt[64];

      /* Blanks around the rule are not part of it */
      while (isspace((unsigned char)*net)) net++;
      for (end = &net[strlen(net)]; (end > net) && isspace((unsigned char)end[-1]); end--) end[-1] = '\0';

      if (*net == '\0') continue;

      snprintf(rule_txt, sizeof(rule_txt), "%s", net);
      sign = net++; /* Either a + or a - */
      bits = 32;    /* No mask: a single address, as the web server reads it */

      if ((slash = strchr(net, '/'))) {
        *slash++ = '\0';
        bits = strtoul(slash, &end, 10);

        if ((*slash == '\0') || (*end != '\0') || (bits > 32)) bits = (u_int32_t)-1;
      }

      if (((*sign != '+') && (*sign != '-')) || (bits > 32) ||
          (inet_pton(AF_INET, net, &ipaddr) != 1)) {
        /* Skipping a rule would allow what it was meant to deny */
        ntop->getTrace()->traceEvent(TRACE_ERROR,
                                     "Invalid Access Control List rule '%s': "
                                     "expected [+|-]x.x.x.x[/x]",
                                     rule_txt);
        invalid_rule = true;
        break;
      } else {
        char rule[32];

        mask = bits ? (0xFFFFFFFF << (32 - bits)) : 0;
        ipaddr.s_addr = htonl(ntohl(ipaddr.s_addr) & mask);
        snprintf(rule, sizeof(rule), "%c%s/%d", *sign, inet_ntoa(ipaddr),
                 bits);
        rules.push_back(std::make_pair(bits, std::string(rule)));
      }
    }

    if (invalid_rule) {
      /* What the list was meant to deny is not known: localhost only */
      rules.clear();
      rules.push_back(std::make_pair(32, std::string("+127.0.0.1/32")));
    } else if (rules.empty()) /* Only blanks */
      rules.push_back(std::make_pair(0, std::string("+0.0.0.0/0")));

    /*
      The web server applies the last rule that matches: pass it the rules
      from the shortest prefix to the longest one, so that with overlapping
      networks the longest match wins regardless of the order in which they
      have been configured (rules with the same prefix keep their order)
    */
    std::stable_sort(rules.begin(), rules.end(),
                     [](const std::pair<u_int32_t, std::string>& a,
                        const std::pair<u_int32_t, std::string>& b) {
                       return (a.first < b.first);
                     });

    for (u_int i = 0; i < rules.size(); i++) {
      if (num++) acl += ",";
      acl += rules[i].second;
    }

    ntop->getTrace()->traceEvent(TRACE_NORMAL, "Access Control List set to: %s",
                                 acl.c_str());
  }

  if (acl_key) free(acl_key);
}

/* ****************************************** */

#ifdef NO_SSL_DL
static unsigned char ssl_session_ctx_id[] = PACKAGE_NAME "-" NTOPNG_GIT_RELEASE;

int handle_ssl_verify(int ok, X509_STORE_CTX* ctx) {
  X509* cert;
  char buf[256];
  int err, depth;

  cert = X509_STORE_CTX_get_current_cert(ctx);
  err = X509_STORE_CTX_get_error(ctx);
  depth = X509_STORE_CTX_get_error_depth(ctx);
  X509_NAME_oneline(X509_get_subject_name(cert), buf, sizeof(buf));

  ntop->getTrace()->traceEvent(TRACE_DEBUG,
                               "ssl verify pre=%d cert=%s err=%i depth=%i", ok,
                               buf, err, depth);
  // Never fail, continue SSL/TLS handshake, if client cert is invalid we want
  // to fallback to explicit login
  return 1;
};

int init_client_x509_auth(void* ctx) {
  char buf[256];
  char ssl_ca_path[MAX_PATH];
  char ssl_cert_path[MAX_PATH];
  STACK_OF(X509_NAME) * certnames;

  snprintf(ssl_cert_path, sizeof(ssl_cert_path), "%s/ssl/%s",
           ntop->getPrefs()->get_docs_dir(), CONST_HTTPS_CERT_NAME);
  snprintf(ssl_ca_path, sizeof(ssl_ca_path), "%s/ssl/%s",
           ntop->getPrefs()->get_docs_dir(), CONST_HTTPS_AUTHCA_FILE);

  ntop->fixPath(ssl_ca_path), ntop->fixPath(ssl_cert_path);

  if (!SSL_CTX_set_session_id_context(
          (SSL_CTX*)ctx, ssl_session_ctx_id,
          (sizeof(ssl_session_ctx_id) > SSL_MAX_SSL_SESSION_ID_LENGTH)
              ? SSL_MAX_SSL_SESSION_ID_LENGTH
              : sizeof(ssl_session_ctx_id))) {
    ntop->getTrace()->traceEvent(TRACE_WARNING, "SSL session init failed: %s",
                                 ERR_reason_error_string(ERR_get_error()));
    return 0;
  }

  if (!SSL_CTX_load_verify_locations((SSL_CTX*)ctx, ssl_ca_path, NULL)) {
    ntop->getTrace()->traceEvent(
        TRACE_WARNING, "SSL load client CA from '%s' failed: %s", ssl_ca_path,
        ERR_reason_error_string(ERR_get_error()));
    return 0;
  }

  if (!SSL_CTX_use_certificate_file((SSL_CTX*)ctx, ssl_cert_path, 1) ||
      !SSL_CTX_use_PrivateKey_file((SSL_CTX*)ctx, ssl_cert_path, 1))
    return 0;

  if ((certnames = SSL_load_client_CA_file(ssl_ca_path))) {
    SSL_CTX_set_client_CA_list((SSL_CTX*)ctx, certnames);

    if ((certnames = SSL_CTX_get_client_CA_list((SSL_CTX*)ctx))) {
      for (int i = 0; i < sk_X509_NAME_num(certnames); i++) {
        X509_NAME_oneline(sk_X509_NAME_value(certnames, i), buf, sizeof(buf));
        ntop->getTrace()->traceEvent(TRACE_NORMAL, "SSL loaded CA #%i: %s", i,
                                     buf);
      }
    }
  } else
    ntop->getTrace()->traceEvent(TRACE_WARNING, "No SSL client loaded");

  SSL_CTX_set_verify((SSL_CTX*)ctx, SSL_VERIFY_PEER, handle_ssl_verify);

  ntop->getTrace()->traceEvent(TRACE_NORMAL,
                               "SSL init [ssl_ca_path: %s][ssl_cert_path: %s]",
                               ssl_ca_path, ssl_cert_path);

  return 1;
};
#endif

/* ****************************************** */

HTTPserver::HTTPserver(const char* _docs_dir, const char* _scripts_dir) {
  bool good_ssl_cert = false;
  struct timeval tv;

  if (trace_new_delete)
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "[new] %s", __FILE__);

  memset(ports, 0, sizeof(ports)),
      memset(access_log_path, 0, sizeof(access_log_path));
  use_http = true;

  ntop->getPrefs()->get_http_binding_addresses(&http_binding_addr1,
                                               &http_binding_addr2);
  ntop->getPrefs()->get_https_binding_addresses(&https_binding_addr1,
                                                &https_binding_addr2);

  gui_access_restricted = false;
  can_accept_requests = false;
  httpd_v4 = NULL;

  cur_http_options = 0;

  /* NOTE: to be done before acl_management is passed to addHTTPOption() */
  parseACL(acl_management);

  /* HTTP options */
  addHTTPOption("enable_keep_alive", "no");
  addHTTPOption("listening_ports", ports);
  addHTTPOption("enable_directory_listing", "no");
  addHTTPOption("document_root", _docs_dir);
  addHTTPOption("access_control_list", acl_management.c_str());
  /* (char*)"extra_mime_types", (char*)"" */ /* see mongoose.c */

  addHTTPOption("num_threads",
                ntop->getPrefs()->limitResourcesUsage() ? "3" : "8");

  /* Randomize data */
  gettimeofday(&tv, NULL);
  srand(tv.tv_sec + tv.tv_usec);

#ifdef NO_SSL_DL
  generate_x509_csrf_secret();
#endif

  if ((acl_management != "+0.0.0.0/0") || http_binding_addr1[0] ||
      http_binding_addr2[0] || https_binding_addr1[0] || https_binding_addr2[0])
    gui_access_restricted = true;

  docs_dir = strdup(_docs_dir), scripts_dir = strdup(_scripts_dir);
  ssl_enabled = false;
  httpserver = this;
#ifdef HAVE_NEDGE
  captive_redirect_addr = NULL;
  httpd_captive_v4 = NULL;
#endif

  if (ntop->getPrefs()->get_http_port() == 0) use_http = false;

  if (use_http) {
    snprintf(ports, sizeof(ports), "%s%s%u", http_binding_addr1,
             (http_binding_addr1[0] == '\0') ? "" : ":",
             ntop->getPrefs()->get_http_port());

    if (http_binding_addr2[0] &&
        strcmp(http_binding_addr1, http_binding_addr2)) {
      snprintf(&ports[strlen(ports)], sizeof(ports) - strlen(ports) - 1,
               ",%s:%u", http_binding_addr2, ntop->getPrefs()->get_http_port());
    }
  }

  good_ssl_cert = check_ssl_cert(ssl_cert_path, sizeof(ssl_cert_path));
  if (good_ssl_cert && ntop->getPrefs()->get_https_port() > 0) {
    ssl_enabled = true;

    addHTTPOption("ssl_certificate", ssl_cert_path);

    snprintf(&ports[strlen(ports)], sizeof(ports) - strlen(ports) - 1,
             "%s%s%s%us", use_http ? (char*)"," : "", https_binding_addr1,
             (https_binding_addr1[0] == '\0') ? "" : ":",
             ntop->getPrefs()->get_https_port());

    if (http_binding_addr2[0] &&
        strcmp(https_binding_addr1, https_binding_addr2)) {
      snprintf(&ports[strlen(ports)], sizeof(ports) - strlen(ports) - 1,
               ",%s:%u", https_binding_addr2,
               ntop->getPrefs()->get_https_port());
    }
  }

  if ((!use_http) && (!ssl_enabled)) {
    /* HTTPS requested but not enabled (no certificate) */
    if (ntop->getPrefs()->is_http_port_set()) {
      /* HTTP disabled with -w 0: do not enable it, fail */
      ntop->getTrace()->traceEvent(TRACE_ERROR,
          "The HTTP server is disabled (-w 0) and the HTTPS server cannot "
          "be started (no valid SSL certificate): no web server available");
      exit(-1);
    }

    ntop->getTrace()->traceEvent(TRACE_WARNING,
        "The HTTPS server cannot be started: starting the HTTP server on "
        "the default port %u", CONST_DEFAULT_NTOP_PORT);
    ntop->getPrefs()->set_http_port(CONST_DEFAULT_NTOP_PORT);
    snprintf(ports, sizeof(ports), "%u", CONST_DEFAULT_NTOP_PORT);
    use_http = true;
  }

  if (ntop->getPrefs()->is_access_log_enabled()) {
    snprintf(access_log_path, sizeof(access_log_path), "%s/ntopng_access.log",
             ntop->get_working_dir());

    addHTTPOption("access_log_file", access_log_path);

    ntop->getTrace()->traceEvent(TRACE_NORMAL, "HTTP logs will be stored on %s",
                                 access_log_path);
  }

  http_prefix = ntop->getPrefs()->get_http_prefix(),
  http_prefix_len = strlen(ntop->getPrefs()->get_http_prefix());

#if !defined(__APPLE__) && !defined(__FreeBSD__) && !defined(WIN32)
  if (Utils::gainWriteCapabilities() == -1)
    ntop->getTrace()->traceEvent(TRACE_ERROR, "Unable to enable capabilities");
#endif

  /* NOTE: the HTTP server must be started now as here ntopng still
   * has admin privileges to possibly bind to privileged ports. */
  startHttpServer();

#if !defined(__APPLE__) && !defined(__FreeBSD__) && !defined(WIN32)
  Utils::dropWriteCapabilities();
#endif

  /* NOTE: requests are still rejected until start_accepting_requests is
   * called. */
}

/* ****************************************** */

void HTTPserver::startHttpServer() {
  struct mg_callbacks callbacks;

  memset(&callbacks, 0, sizeof(callbacks));
  callbacks.begin_request = handle_lua_request;
  callbacks.log_message = handle_http_message;

#ifdef NO_SSL_DL
  if (ntop->getPrefs()->is_client_x509_auth_enabled())
    callbacks.init_ssl = init_client_x509_auth;
#endif

#ifdef DEBUG_HTTP_OPTIONS
  {
    const char** k = http_options;

    printf("Dumping %d HTTP options:\n", cur_http_options / 2);

    while (*k && *(k + 1)) {
      printf("  %s=%s\n", *k, *(k + 1));
      k += 2;
    }
  }
#endif

  httpd_v4 = mg_start(&callbacks, NULL, http_options);

  if (httpd_v4 == NULL) {
    ntop->getTrace()->traceEvent(
        TRACE_ERROR, "Unable to start HTTP server (IPv4) on ports %s", ports);
    if (errno) ntop->getTrace()->traceEvent(TRACE_ERROR, "%s", strerror(errno));

    ntop->getTrace()->traceEvent(TRACE_ERROR,
                                 "Either port in use or another ntopng "
                                 "instance is running (using the same port)");
    exit(-1);
  }

  ntop->getTrace()->traceEvent(TRACE_NORMAL, "Web server dirs [%s][%s]",
                               docs_dir, scripts_dir);

  if (use_http)
    ntop->getTrace()->traceEvent(
        TRACE_NORMAL, "HTTP server listening on %s%s%d",
        http_binding_addr1[0] != '\0' ? http_binding_addr1 : (char*)"",
        http_binding_addr1[0] != '\0' ? (char*)":" : (char*)"",
        ntop->getPrefs()->get_http_port());

  if (ssl_enabled)
    ntop->getTrace()->traceEvent(
        TRACE_NORMAL, "HTTPS server listening on %s%s%d",
        https_binding_addr1[0] != '\0' ? https_binding_addr1 : (char*)"",
        https_binding_addr1[0] != '\0' ? (char*)":" : (char*)"",
        ntop->getPrefs()->get_https_port());
}

/* ****************************************** */

HTTPserver::~HTTPserver() {
  if (trace_new_delete)
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "[delete] %s", __FILE__);

  if (httpd_v4) mg_stop(httpd_v4);
#ifdef HAVE_NEDGE
  if (httpd_captive_v4) mg_stop(httpd_captive_v4);
  if (captive_redirect_addr) free(captive_redirect_addr);
#endif

  free(docs_dir), free(scripts_dir);

  ntop->getTrace()->traceEvent(TRACE_NORMAL, "HTTP server terminated");
};

/* ****************************************** */

#ifdef HAVE_NEDGE

void HTTPserver::startCaptiveServer() {
  struct mg_callbacks captive_callbacks;
  char captive_port[64];
  char access_log_path[MAX_PATH + 32] = {0};

  snprintf(captive_port, sizeof(captive_port), "%u", CAPTIVE_PORTAL_PORT);

  static const char* http_captive_options[] = {
      (char*)"listening_ports",
      captive_port,
      (char*)"enable_directory_listing",
      (char*)"no",
      (char*)"document_root",
      (char*)docs_dir,
      (char*)"num_threads",
      (char*)"10",
      NULL,
      NULL,
      NULL,
      NULL,
      NULL};

  if (ntop->getPrefs()->is_access_log_enabled()) {
    int i;

    snprintf(access_log_path, sizeof(access_log_path), "%s/captive_access.log",
             ntop->get_working_dir());

    for (i = 0; http_captive_options[i] != NULL; i++);

    http_captive_options[i] = (char*)"access_log_file",
    http_captive_options[i + 1] = access_log_path;
    ntop->getTrace()->traceEvent(
        TRACE_NORMAL, "Captive portal HTTP logs will be stored on %s",
        access_log_path);
  }

  if (httpd_captive_v4) {
    mg_stop(httpd_captive_v4);
    httpd_captive_v4 = NULL;
  }

  if (ntop->getPrefs()->isCaptivePortalEnabled()) {
    /* TODO: make simpler callbacks for the captive portal */
    memset(&captive_callbacks, 0, sizeof(captive_callbacks));
    captive_callbacks.begin_request = handle_lua_request;
    captive_callbacks.log_message = handle_http_message;

    httpd_captive_v4 = mg_start(&captive_callbacks, NULL, http_captive_options);

    if (httpd_captive_v4 == NULL) {
      ntop->getTrace()->traceEvent(
          TRACE_ERROR,
          "Unable to start HTTP (captive) server (IPv4) on port %s. "
          "Captive portal needs port %s. Make sure this port"
          "is not in use by ntopng (option -w) or by any other process.",
          captive_port, captive_port);

      if (errno)
        ntop->getTrace()->traceEvent(TRACE_ERROR, "%s", strerror(errno));

      exit(-1);
    } else
      ntop->getTrace()->traceEvent(TRACE_NORMAL,
                                   "HTTP (captive) server listening on port %s",
                                   captive_port);
  }
}
#endif

/* ****************************************** */

void HTTPserver::addHTTPOption(const char* k, const char* v) {
  const int max_http_options = sizeof(http_options) / sizeof(http_options[0]);

  if (httpd_v4) {
    ntop->getTrace()->traceEvent(TRACE_ERROR,
                                 "HTTPserver::addHTTPOption called after HTTP "
                                 "server start. Please report this bug.");
    throw 1;
  }

  /* NOTE: last two buckets in http_options are reserved for NULL,NULL */
  if (cur_http_options + 4 > max_http_options) {
    ntop->getTrace()->traceEvent(
        TRACE_ERROR, "Max HTTP options reached. Please report this bug.");
    throw 1;
  }

  http_options[cur_http_options++] = k;
  http_options[cur_http_options++] = v;
  http_options[cur_http_options + 0] = NULL;
  http_options[cur_http_options + 1] = NULL;
}

/* ****************************************** */

bool HTTPserver::accepts_requests() {
  return (can_accept_requests && !ntop->getGlobals()->isShutdown());
};
