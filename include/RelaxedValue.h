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

#ifndef _RELAXED_VALUE_H_
#define _RELAXED_VALUE_H_

/*
  A value written by one thread and read by others without a lock: statistics
  updated by packet processing or housekeeping, runtime preferences reloaded
  from Redis, read by Lua and REST. Declare the field as RelaxedValue<T> and
  use it as a plain value: reads and writes are relaxed atomic loads and
  stores, so the readers never race with the writer (no torn or cached
  values, ThreadSanitizer clean), copies of a live object included.
  Not std::atomic: '++' and '+=' are a load plus a store, not fetch_add (no
  lock prefix: clang emits the same 'add mem, reg' of a plain field), so only
  one thread may increment: two would lose increments, as with a plain field.
  Plain assignments may come from any thread.
  Relaxed orders nothing between different fields: a reader may see one field
  updated and another one not yet. A pointer to data written before it needs
  a release store and an acquire load instead (see Prefs::getHttpIndexPage).
  Same size and layout as T; T up to 8 bytes (integers, bool, float, enum).
*/

template <typename T>
class RelaxedValue {
 private:
  T value;

  inline void store(T v) { __atomic_store(&value, &v, __ATOMIC_RELAXED); }

 public:
  RelaxedValue() : value() {}
  RelaxedValue(T v) { store(v); }
  /* The source may be live: read it atomically */
  RelaxedValue(const RelaxedValue& c) { store(c); }
  inline RelaxedValue& operator=(const RelaxedValue& c) {
    store(c);
    return (*this);
  }
  inline RelaxedValue& operator=(T v) {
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
  inline RelaxedValue& operator+=(T v) {
    store(value + v);
    return (*this);
  }
  inline RelaxedValue& operator|=(T v) {
    store(value | v);
    return (*this);
  }
  inline RelaxedValue& operator-=(T v) {
    store(value - v);
    return (*this);
  }
  inline RelaxedValue& operator++() { return (*this += 1); }
  inline T operator++(int) {
    T old = value;

    store(old + 1);
    return (old);
  }
  inline RelaxedValue& operator--() { return (*this -= 1); }
  inline T operator--(int) {
    T old = value;

    store(old - 1);
    return (old);
  }
};

/*
  A pointer replaced by one thread while other threads read it: every store
  is a release and every read an acquire, so a reader that gets the new
  pointer also sees the object fully built. Plain moves on x86. Freeing the
  old object is up to the writer (e.g. deferred, see Host::checkStatsReset).
*/
template <typename T>
class PublishedPtr {
 private:
  T* ptr;

 public:
  PublishedPtr() : ptr(NULL) {}
  inline PublishedPtr& operator=(T* p) {
    __atomic_store_n(&ptr, p, __ATOMIC_RELEASE);
    return (*this);
  }
  inline operator T*() const { return (__atomic_load_n(&ptr, __ATOMIC_ACQUIRE)); }
  inline T* operator->() const { return (__atomic_load_n(&ptr, __ATOMIC_ACQUIRE)); }
};

#endif /* _RELAXED_VALUE_H_ */
