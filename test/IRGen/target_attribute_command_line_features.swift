// RUN: %swift -target x86_64-unknown-linux-gnu -enable-experimental-feature TargetAttribute -emit-ir -parse-stdlib -parse-as-library %s -o - | %FileCheck %s --check-prefixes=CHECK,DEFAULT
// RUN: %swift -target x86_64-unknown-linux-gnu -enable-experimental-feature TargetAttribute -emit-ir -parse-stdlib -parse-as-library -Xcc -mavx2 %s -o - | %FileCheck %s --check-prefixes=CHECK,AVX2

// REQUIRES: swift_feature_TargetAttribute
// REQUIRES: CODEGENERATOR=X86

// CHECK: define {{.*}}@"$s{{.*}}withFeature{{.*}}"(i64 %0) [[FEATURE_ATTRS:#[0-9]+]]
@_target("popcnt")
public func withFeature(_ x: Builtin.Int64) -> Builtin.Int64 {
  return x
}

// DEFAULT: attributes [[FEATURE_ATTRS]] = {{.*}}"target-features"="{{[^"]*}}+cx16{{[^"]*}}+popcnt{{[^"]*}}"
// AVX2: attributes [[FEATURE_ATTRS]] = {{.*}}"target-features"="{{[^"]*}}+avx2{{[^"]*}}+cx16{{[^"]*}}+popcnt{{[^"]*}}"
