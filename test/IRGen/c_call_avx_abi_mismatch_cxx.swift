// RUN: %empty-directory(%t)
// RUN: split-file %s %t
// RUN: %target-swift-frontend -emit-ir -parse-as-library -target x86_64-apple-macos13.0 -cxx-interoperability-mode=default -enable-experimental-feature TargetAttribute -I %t -verify %t/main.swift -o /dev/null

// REQUIRES: OS=macosx
// REQUIRES: CODEGENERATOR=X86
// REQUIRES: swift_feature_TargetAttribute

//--- module.modulemap
module CxxAVX {
  header "avx.h"
  requires cplusplus
}

//--- avx.h
typedef unsigned char v32 __attribute__((vector_size(32)));
typedef struct { v32 v; } wrapped;

struct S {
  __attribute__((target("avx2"))) S(wrapped a);
  __attribute__((target("avx2"))) long method(v32 a) const;
  __attribute__((target("avx2"))) long wrappedMethod(wrapped a) const;
};

//--- main.swift
import CxxAVX

public func baseToAVX2Method(_ s: S, _ a: SIMD32<UInt8>) -> Int {
  s.method(a) // expected-error {{calling 'S::method' from a function without 'avx' changes the ABI of its argument of type 'SIMD32<UInt8>'}}
}

public func baseToAVX2WrappedMethod(_ s: S, _ a: wrapped) -> Int {
  s.wrappedMethod(a) // expected-error {{calling 'S::wrappedMethod' from a function without 'avx' changes the ABI of its argument of type 'wrapped'}}
}

public func baseToAVX2Constructor(_ a: wrapped) -> S {
  S(a) // expected-error {{calling 'S::S' from a function without 'avx' changes the ABI of its argument of type 'wrapped'}}
}
