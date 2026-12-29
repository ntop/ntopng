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

#include <openssl/crypto.h>
#include <openssl/evp.h>
#include <openssl/hmac.h>

#ifdef WIN32
extern "C" { int RAND_bytes(unsigned char* buf, int num); };
#else
#include <openssl/rand.h>
#endif

#define PASSWORD_HASH_PREFIX "$pbkdf2-sha256$"

/* ******************************************* */

static void to_hex(const u_char* in, u_int in_len, char* out) {
  for (u_int i = 0; i < in_len; i++) snprintf(&out[i * 2], 3, "%02x", in[i]);
}

/* ******************************************* */

/* Reads exactly out_len bytes, returns what follows them (NULL on error) */
static const char* from_hex(const char* in, u_char* out, u_int out_len) {
  for (u_int i = 0; i < out_len * 2; i++) {
    u_char v;

    if ((in[i] >= '0') && (in[i] <= '9'))
      v = in[i] - '0';
    else if ((in[i] >= 'a') && (in[i] <= 'f'))
      v = in[i] - 'a' + 10;
    else
      return (NULL);

    out[i / 2] = (i % 2) ? (out[i / 2] | v) : (v << 4);
  }

  return (&in[out_len * 2]);
}

/* ******************************************* */

bool PasswordHash::parse(const char* stored, u_int* iterations, u_char* salt,
                         u_char* hash) {
  const size_t prefix_len = sizeof(PASSWORD_HASH_PREFIX) - 1;
  const char* p = &stored[prefix_len];
  u_int64_t n = 0;

  if (strncmp(stored, PASSWORD_HASH_PREFIX, prefix_len) != 0) return (false);

  for (; (*p >= '0') && (*p <= '9'); p++) {
    n = (n * 10) + (*p - '0');
    if (n > max_iterations) return (false);
  }

  if ((n == 0) || (*p++ != '$')) return (false);
  if (((p = from_hex(p, salt, salt_len)) == NULL) || (*p++ != '$'))
    return (false);
  if (((p = from_hex(p, hash, hash_len)) == NULL) || (*p != '\0'))
    return (false);

  *iterations = (u_int)n;
  return (true);
}

/* ******************************************* */

bool PasswordHash::derive(const char* password, const u_char* salt,
                          u_int iterations, u_char* hash) {
  return (PKCS5_PBKDF2_HMAC(password, (int)strlen(password), salt, salt_len,
                            (int)iterations, EVP_sha256(), hash_len,
                            hash) == 1);
}

/* ******************************************* */

bool PasswordHash::create(const char* password, char* out, size_t out_len) {
  u_char salt[salt_len], hash[hash_len];
  char salt_hex[(salt_len * 2) + 1], hash_hex[(hash_len * 2) + 1];
  int len;

  if (RAND_bytes(salt, sizeof(salt)) != 1) return (false);
  if (!derive(password, salt, num_iterations, hash)) return (false);

  to_hex(salt, salt_len, salt_hex);
  to_hex(hash, hash_len, hash_hex);

  len = snprintf(out, out_len, "%s%u$%s$%s", PASSWORD_HASH_PREFIX,
                 num_iterations, salt_hex, hash_hex);

  return ((len > 0) && ((size_t)len < out_len));
}

/* ******************************************* */

bool PasswordHash::verify(const char* password, const char* stored) {
  u_char salt[salt_len], expected[hash_len], hash[hash_len];
  u_int iterations;

  if (!parse(stored, &iterations, salt, expected)) return (false);
  if (!derive(password, salt, iterations, hash)) return (false);

  return (CRYPTO_memcmp(hash, expected, hash_len) == 0);
}

/* ******************************************* */

bool PasswordHash::verifyUser(const char* user, const char* password,
                              const char* stored) {
  /* For each user the last password that was right, as HMAC with a random key
     that never leaves this process. The HMAC includes the stored hash, thus it
     is no longer valid when the password is changed. */
  static Mutex cache_lock;
  static std::map<std::string, std::string> cache;
  static u_char key[32];
  static bool has_key = false;
  u_char mac[EVP_MAX_MD_SIZE];
  u_int mac_len = 0;
  std::string msg(stored);
  bool use_cache, found = false;

  msg += '$';
  msg += password;

  cache_lock.lock(__FILE__, __LINE__);
  if (!has_key) has_key = (RAND_bytes(key, sizeof(key)) == 1);
  use_cache = has_key &&
              (HMAC(EVP_sha256(), key, sizeof(key), (const u_char*)msg.data(),
                    msg.size(), mac, &mac_len) != NULL);
  if (use_cache) {
    std::map<std::string, std::string>::const_iterator it = cache.find(user);

    found = (it != cache.end()) && (it->second.size() == mac_len) &&
            (CRYPTO_memcmp(it->second.data(), mac, mac_len) == 0);
  }
  cache_lock.unlock(__FILE__, __LINE__);

  if (found) return (true);
  if (!verify(password, stored)) return (false);

  if (use_cache) {
    cache_lock.lock(__FILE__, __LINE__);
    cache[user] = std::string((const char*)mac, mac_len);
    cache_lock.unlock(__FILE__, __LINE__);
  }

  return (true);
}

/* ******************************************* */

bool PasswordHash::isOutdated(const char* stored) {
  u_char salt[salt_len], hash[hash_len];
  u_int iterations;

  return (!parse(stored, &iterations, salt, hash) ||
          (iterations < num_iterations));
}
