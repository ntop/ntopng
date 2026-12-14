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

#ifndef _GEOLOCATION_H_
#define _GEOLOCATION_H_

#include "ntop_includes.h"

struct asn_info_query_ctx_t {
  char* handle_buf;
  u_int handle_len;
  char* desc_buf;
  u_int desc_len;
  bool found;
};

class Geolocation {
 private:
#ifdef HAVE_MAXMINDDB
  MMDB_s geo_ip_asn_mmdb, geo_ip_city_mmdb;
  bool loadGeoDB(const char* base_path, const char* db_name,
                 MMDB_s* const mmdb) const;
  bool mmdbs_ok;
#endif

#define TEST_GEOLOCATION 1
#ifdef TEST_GEOLOCATION
  void testme();
#endif

  /* ASNs whose name has to be asked to RIPE stat (by asnResolveLoop) */
  std::deque<u_int32_t> asnToResolve;
  Mutex asnToResolveLock;
  pthread_t asnResolveThread;
  bool asnResolveThreadRunning;

  void queueASNToResolve(u_int32_t asn);
  void resolveASName(u_int32_t asn);

 public:
  Geolocation();
  ~Geolocation();

  void startASNResolveLoop();
  void asnResolveLoop();

  inline bool isAvailable() {
#ifdef HAVE_MAXMINDDB
    return (mmdbs_ok);
#else
    return (false);
#endif
  };
  bool getAS(IpAddress* addr, u_int32_t* asn, char** asname);
  bool getInfo(IpAddress* addr, char** continent_code, char** country_code,
               char** city, float* latitude, float* longitude);
  static void freeInfo(char** continent_code, char** country_code, char** city);
  bool getASName(u_int32_t asn, char* handle, u_int handle_len,
                 char* description, u_int description_len);
};

#endif /* _GEOLOCATION_H_ */
