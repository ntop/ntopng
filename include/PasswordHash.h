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

#ifndef _PASSWORD_HASH_H_
#define _PASSWORD_HASH_H_

#include "ntop_includes.h"

/* $pbkdf2-sha256$<iterations>$<salt, hex>$<hash, hex> and the \0 */
#define NTOP_PASSWORD_HASH_LEN 160

/*
  Hash of the passwords of the local users, as stored in Redis.

  It is salted and slow, so that the passwords cannot be read from a copy of
  the Redis data with a table or with a fast dictionary attack.
*/
class PasswordHash {
 private:
  static const u_int num_iterations = 600000;
  static const u_int max_iterations = 100000000;
  static const u_int salt_len = 16, hash_len = 32;

  static bool parse(const char* stored, u_int* iterations, u_char* salt,
                    u_char* hash);
  static bool derive(const char* password, const u_char* salt, u_int iterations,
                     u_char* hash);

 public:
  /* Writes the hash of the password in out (NTOP_PASSWORD_HASH_LEN bytes) */
  static bool create(const char* password, char* out, size_t out_len);
  /* Checks the password against a hash written by create() */
  static bool verify(const char* password, const char* stored);
  /* The same for the password of a user. It is slow only the first time: a
     client with HTTP basic authentication sends the password every time */
  static bool verifyUser(const char* user, const char* password,
                         const char* stored);
  /* true if the hash was not written by create() with the current settings */
  static bool isOutdated(const char* stored);
};

#endif /* _PASSWORD_HASH_H_ */
