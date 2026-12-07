// RUN: %empty-directory(%t)
// RUN: split-file %s %t
// RUN: %target-swift-frontend -emit-irgen -parse-as-library -target x86_64-apple-macos13.0 -enable-experimental-feature TargetAttribute -I %t %t/main.swift | %FileCheck %s

// REQUIRES: objc_interop
// REQUIRES: OS=macosx
// REQUIRES: CODEGENERATOR=X86
// REQUIRES: swift_feature_TargetAttribute

//--- module.modulemap
module CObjCDirectABI {
  header "abi.h"
}

//--- abi.h
typedef unsigned char v32 __attribute__((vector_size(32)));

__attribute__((objc_root_class))
@interface Direct
- (long)direct:(v32)a __attribute__((objc_direct));
@end

//--- main.swift
import CObjCDirectABI

// CHECK-LABEL: define {{.*}}@"$s{{.*}}avx2DirectCall{{.*}}"
// CHECK: [[TEMPORARY:%.*]] = alloca %Ts6SIMD32Vys5UInt8VG, align 16
// CHECK: call i64 @"\01-[Direct direct:]"(ptr %{{.*}}, ptr byval(%Ts6SIMD32Vys5UInt8VG) align 16 [[TEMPORARY]])
@_target("avx2")
public func avx2DirectCall(_ d: Direct, _ a: SIMD32<UInt8>) -> Int {
  d.direct(a)
}
