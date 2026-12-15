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

#ifndef _SINGLE_WRITER_COUNTER_H_
#define _SINGLE_WRITER_COUNTER_H_

/*
  Statistics written by one thread (packet processing or housekeeping) and
  read by others (Lua, REST). Declare the field as SingleWriterCounter<T> and
  use it as a plain number: reads and writes are relaxed atomic loads and
  stores, so the readers never race with the writer (no torn or cached
  values, ThreadSanitizer clean), copies of a live object included.
  Not std::atomic: '++' and '+=' are a load plus a store, not fetch_add (no
  lock prefix: clang emits the same 'add mem, reg' of a plain field). Only one
  thread may write: two writers lose increments, as with a plain field.
  Relaxed orders nothing between different fields: a reader may see one field
  updated and another one not yet.
  Same size and layout as T; T up to 8 bytes (integers, float, enum).
*/

template <typename T>
class SingleWriterCounter {
 private:
  T value;

  inline void store(T v) { __atomic_store(&value, &v, __ATOMIC_RELAXED); }

 public:
  SingleWriterCounter() : value() {}
  SingleWriterCounter(T v) { store(v); }
  /* The source may be live: read it atomically */
  SingleWriterCounter(const SingleWriterCounter& c) { store(c); }
  inline SingleWriterCounter& operator=(const SingleWriterCounter& c) {
    store(c);
    return (*this);
  }
  inline SingleWriterCounter& operator=(T v) {
    store(v);
    return (*this);
  }

  /* Read, from any thread */
  inline operator T() const {
    T v;

    __atomic_load(&value, &v, __ATOMIC_RELAXED);
    return (v);
  }

  /* Write, from the writer thread only: it reads its own value plainly */
  inline SingleWriterCounter& operator+=(T v) {
    store(value + v);
    return (*this);
  }
  inline SingleWriterCounter& operator++() { return (*this += 1); }
  inline T operator++(int) {
    T old = value;

    store(old + 1);
    return (old);
  }
};

#endif /* _SINGLE_WRITER_COUNTER_H_ */
