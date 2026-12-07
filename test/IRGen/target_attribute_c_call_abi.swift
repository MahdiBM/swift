// RUN: %empty-directory(%t)
// RUN: split-file %s %t
// RUN: %target-swift-frontend -emit-irgen -parse-as-library -target x86_64-apple-macos13.0 -enable-experimental-feature TargetAttribute -I %t %t/main.swift | %FileCheck %s

// REQUIRES: OS=macosx
// REQUIRES: CODEGENERATOR=X86
// REQUIRES: swift_feature_TargetAttribute

//--- module.modulemap
module CTargetABI {
  header "abi.h"
}

//--- abi.h
typedef unsigned char v32 __attribute__((vector_size(32)));
typedef struct { v32 v; } wrapped;
typedef long (*fn)(v32 a);

static inline __attribute__((always_inline, target("avx2")))
v32 avx2_inline(v32 a) { return a; }

__attribute__((target("avx2"))) v32 avx2_external(v32 a);
__attribute__((target("avx2"))) long avx2_wrapped(wrapped a);

long base_arg(v32 a);

//--- main.swift
import CTargetABI

// CHECK-LABEL: define {{.*}}@"$s{{.*}}avx2InlineCall{{.*}}"
// CHECK-NOT: byval
// CHECK: call <32 x i8> @avx2_inline(<32 x i8> %{{.*}})
// CHECK-NOT: byval
@_target("avx2")
public func avx2InlineCall(_ a: SIMD32<UInt8>) -> SIMD32<UInt8> {
  avx2_inline(a)
}

// CHECK-LABEL: define {{.*}}@"$s{{.*}}avx2ExternalCall{{.*}}"
// CHECK: call <32 x i8> @avx2_external(<32 x i8> %{{.*}})
// CHECK: declare <32 x i8> @avx2_external(<32 x i8>{{.*}})
@_target("avx2")
public func avx2ExternalCall(_ a: SIMD32<UInt8>) -> SIMD32<UInt8> {
  avx2_external(a)
}

// CHECK-LABEL: define {{.*}}@"$s{{.*}}avx2WrappedCall{{.*}}"
// CHECK: call i64 @avx2_wrapped(<32 x i8> %{{.*}})
@_target("avx2")
public func avx2WrappedCall(_ a: wrapped) -> Int {
  avx2_wrapped(a)
}

// CHECK-LABEL: define {{.*}}@"$s{{.*}}avx2PointerCall{{.*}}"
// CHECK: call i64 %{{.*}}(<32 x i8>
@_target("avx2")
public func avx2PointerCall(_ f: fn, _ a: SIMD32<UInt8>) -> Int {
  f(a)
}

// CHECK-LABEL: define {{.*}}@"$s{{.*}}basePointerCall{{.*}}"
// CHECK: [[TEMPORARY:%.*]] = alloca %Ts6SIMD32Vys5UInt8VG, align 16
// CHECK: call i64 %{{.*}}(ptr byval(%Ts6SIMD32Vys5UInt8VG) align 16 [[TEMPORARY]])
public func basePointerCall(_ f: fn, _ a: SIMD32<UInt8>) -> Int {
  f(a)
}

// CHECK-LABEL: define {{.*}}@"$s{{.*}}popcntCall{{.*}}"
// CHECK: [[TEMPORARY:%.*]] = alloca %Ts6SIMD32Vys5UInt8VG, align 16
// CHECK: call i64 @base_arg(ptr byval(<32 x i8>) align 16 [[TEMPORARY]])
@_target("popcnt")
public func popcntCall(_ a: SIMD32<UInt8>) -> Int {
  base_arg(a)
}

@_cdecl("cdecl_wrapped")
public func cdeclWrapped(_ a: wrapped) -> Int { 0 }

// CHECK-LABEL: define {{.*}}@"$s{{.*}}avx2CDeclCall{{.*}}"
// CHECK: [[TEMPORARY:%.*]] = alloca %TSo7wrappeda, align 16
// CHECK: call i64 @cdecl_wrapped(ptr byval(%TSo7wrappeda) align 16 [[TEMPORARY]])
@_target("avx2")
public func avx2CDeclCall(_ a: wrapped) -> Int {
  let f: @convention(c) (wrapped) -> Int = cdeclWrapped
  return f(a)
}
