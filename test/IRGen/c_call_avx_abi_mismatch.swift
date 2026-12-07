// RUN: %empty-directory(%t)
// RUN: split-file %s %t
// RUN: %target-swift-frontend -emit-ir -parse-as-library -target x86_64-apple-macos13.0 -enable-experimental-feature TargetAttribute -I %t -verify %t/main.swift -o /dev/null

// REQUIRES: OS=macosx
// REQUIRES: CODEGENERATOR=X86
// REQUIRES: swift_feature_TargetAttribute

//--- module.modulemap
module CAVX {
  header "avx.h"
}

//--- avx.h
typedef unsigned char v32 __attribute__((vector_size(32)));
typedef unsigned char v64 __attribute__((vector_size(64)));
typedef struct { v32 v; } wrapped;

__attribute__((target("avx2"))) long avx2_arg(v32 a);
__attribute__((target("avx2"))) v32 avx2_result(void);
__attribute__((target("avx2"))) v32 avx2_all(v32 a, v32 b);
__attribute__((target("avx2"))) long avx2_wrapped(wrapped a);
__attribute__((target("avx2"))) long avx2_arg512(v64 a);
static inline __attribute__((always_inline, target("avx2")))
long avx2_inline(v32 a) { return a[0]; }

long base_arg(v32 a);
v32 base_result(void);

__attribute__((swiftcall)) void base_swiftcc(void);

typedef long (*base_fn)(v32 a);

//--- main.swift
import CAVX

public func baseToAVX2Arg(_ a: SIMD32<UInt8>) -> Int {
  avx2_arg(a) // expected-error {{calling 'avx2_arg' from a function without 'avx' changes the ABI of its argument of type 'SIMD32<UInt8>'}}
}

public func baseToAVX2InlineArg(_ a: SIMD32<UInt8>) -> Int {
  avx2_inline(a) // expected-error {{calling 'avx2_inline' from a function without 'avx' changes the ABI of its argument of type 'SIMD32<UInt8>'}}
}

public func baseToAVX2Result() -> SIMD32<UInt8> {
  avx2_result() // expected-error {{calling 'avx2_result' from a function without 'avx' changes the ABI of its result of type 'SIMD32<UInt8>'}}
}

public func baseToAVX2All(_ a: SIMD32<UInt8>) -> SIMD32<UInt8> {
  avx2_all(a, a) // expected-error {{calling 'avx2_all' from a function without 'avx' changes the ABI of its argument of type 'SIMD32<UInt8>'}}
}

public func baseToAVX2WrappedArg(_ a: wrapped) -> Int {
  avx2_wrapped(a) // expected-error {{calling 'avx2_wrapped' from a function without 'avx' changes the ABI of its argument of type 'wrapped'}}
}

@_target("avx2")
public func avx2ToBaseArg(_ a: SIMD32<UInt8>) -> Int {
  base_arg(a) // expected-error {{calling 'base_arg' from a function with 'avx' changes the ABI of its argument of type 'SIMD32<UInt8>'}}
}

@_target("avx2")
public func avx2ToBaseResult() -> SIMD32<UInt8> {
  base_result() // expected-error {{calling 'base_result' from a function with 'avx' changes the ABI of its result of type 'SIMD32<UInt8>'}}
}

@_target("avx512f")
public func avx512ToAVX2Arg512(_ a: SIMD64<UInt8>) -> Int {
  avx2_arg512(a) // expected-error {{calling 'avx2_arg512' from a function with 'avx512f' changes the ABI of its argument of type 'SIMD64<UInt8>'}}
}

@_target("avx2")
public func avx2ToAVX2(_ a: SIMD32<UInt8>, _ w: wrapped) -> Int {
  _ = avx2_result()
  _ = avx2_wrapped(w)
  _ = avx2_inline(a)
  return avx2_arg(a)
}

public func baseToBase(_ a: SIMD32<UInt8>) -> Int {
  _ = base_result()
  return base_arg(a)
}

@_target("popcnt")
public func popcntToBase(_ a: SIMD32<UInt8>) -> Int {
  _ = base_result()
  return base_arg(a)
}

@_target("avx2")
public func avx2ToSwiftCC() {
  base_swiftcc()
}

@_target("avx2")
public func avx2ToFunctionPointer(_ f: base_fn, _ a: SIMD32<UInt8>) -> Int {
  f(a)
}
