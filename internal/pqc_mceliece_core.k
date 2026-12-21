namespace pqc_mceliece_core;

import std;

// GF(2^6) with primitive polynomial x^6 + x + 1 = 0x43: O(1) log/antilog & Artin-Schreier LUTs
let GF_EXP: u8[128] = [
    1, 2, 4, 8, 16, 32, 3, 6, 12, 24, 48, 35, 5, 10, 20, 40,
    19, 38, 15, 30, 60, 59, 53, 41, 17, 34, 7, 14, 28, 56, 51, 37,
    9, 18, 36, 11, 22, 44, 27, 54, 47, 29, 58, 55, 45, 25, 50, 39,
    13, 26, 52, 43, 21, 42, 23, 46, 31, 62, 63, 61, 57, 49, 33, 1,
    2, 4, 8, 16, 32, 3, 6, 12, 24, 48, 35, 5, 10, 20, 40, 19,
    38, 15, 30, 60, 59, 53, 41, 17, 34, 7, 14, 28, 56, 51, 37, 9,
    18, 36, 11, 22, 44, 27, 54, 47, 29, 58, 55, 45, 25, 50, 39, 13,
    26, 52, 43, 21, 42, 23, 46, 31, 62, 63, 61, 57, 49, 33, 1, 2,
];

let GF_LOG: u8[64] = [
    0, 0, 1, 6, 2, 12, 7, 26, 3, 32, 13, 35, 8, 48, 27, 18,
    4, 24, 33, 16, 14, 52, 36, 54, 9, 45, 49, 38, 28, 41, 19, 56,
    5, 62, 25, 11, 34, 31, 17, 47, 15, 23, 53, 51, 37, 44, 55, 40,
    10, 61, 46, 30, 50, 22, 39, 43, 29, 60, 42, 21, 20, 59, 57, 58,
];

let ALPHA1: u8[32] = [
    1, 2, 4, 8, 16, 32, 3, 6, 12, 24, 48, 35, 5, 10, 20, 40,
    19, 38, 15, 30, 60, 59, 53, 41, 17, 34, 7, 14, 28, 56, 51, 37,
];

let ALPHA3: u8[32] = [
    1, 8, 3, 24, 5, 40, 15, 59, 17, 14, 51, 18, 22, 54, 58, 25,
    13, 43, 23, 62, 57, 1, 8, 3, 24, 5, 40, 15, 59, 17, 14, 51,
];

// Solution w0 to w^2 + w = c in GF(2^6) for trace-0 elements c in [0, 32)
let QUAD_ROOT: u8[32] = [
    0, 58, 38, 28, 36, 30, 2, 56, 20, 46, 50, 8, 48, 10, 22, 44,
    32, 26, 6, 60, 4, 62, 34, 24, 52, 14, 18, 40, 16, 42, 54, 12,
];

let CTZ_LUT: u8[64] = [
    0, 1, 48, 2, 57, 49, 28, 3, 61, 58, 50, 42, 38, 29, 17, 4,
    62, 55, 59, 36, 53, 51, 43, 22, 45, 39, 33, 30, 24, 18, 12, 5,
    63, 47, 56, 27, 60, 41, 37, 16, 54, 35, 52, 21, 44, 32, 23, 11,
    46, 26, 40, 15, 34, 20, 31, 10, 25, 14, 19, 9, 13, 8, 7, 6,
];

// Branchless SWAR 32-bit popcount
inline fn popcount32(x_in: u64) -> i64 {
    var x = x_in & 0xFFFFFFFF;
    x = x - ((x >> 1) & 0x55555555);
    x = (x & 0x33333333) + ((x >> 2) & 0x33333333);
    return (((((x + (x >> 4)) & 0x0f0f0f0f) * 0x01010101) >> 24) & 0xFF) as i64;
}

// Sparse CTZ syndromes S1 = sum alpha^i, S3 = sum (alpha^i)^3: O(popcount(e_vec)) iterations!
inline fn compute_s1(e_vec: u64) -> i64 {
    var e = e_vec & 0xFFFFFFFF;
    var s1: i64 = 0;
    while e != 0 {
        let lsb = e & (0 - e);
        let i = CTZ_LUT[(((lsb * 0x03f79d71b4cb0a89) >> 58) & 63) as i64] as i64;
        s1 ^= ALPHA1[i & 31] as i64;
        e &= e - 1;
    }
    return s1;
}

inline fn compute_s3(e_vec: u64) -> i64 {
    var e = e_vec & 0xFFFFFFFF;
    var s3: i64 = 0;
    while e != 0 {
        let lsb = e & (0 - e);
        let i = CTZ_LUT[(((lsb * 0x03f79d71b4cb0a89) >> 58) & 63) as i64] as i64;
        s3 ^= ALPHA3[i & 31] as i64;
        e &= e - 1;
    }
    return s3;
}

// O(1) Artin-Schreier algebraic decoder for z^2 + s1*z + (s1^2 + s3/s1) == 0 in GF(2^6) (0 loops!)
inline fn decode_t2(s1: i64, s3: i64) -> u64 {
    if s1 == 0 { return 0; }
    let ls1 = GF_LOG[s1 & 63] as i64;
    var tri = ls1 * 3;
    tri -= if tri >= 126 { 126 } else if tri >= 63 { 63 } else { 0 };
    let ratio = if s3 == 0 { 0 } else { GF_EXP[((GF_LOG[s3 & 63] as i64) + 63 - tri) & 127] as i64 };
    let c = 1 ^ ratio;
    if c >= 32 { return 0; }
    let w0 = QUAD_ROOT[c & 31] as i64;
    let z0 = if w0 == 0 { 0 } else { GF_EXP[(ls1 + (GF_LOG[w0 & 63] as i64)) & 127] as i64 };
    let z1 = z0 ^ s1;
    let p0 = GF_LOG[z0 & 63] as i64;
    let p1 = GF_LOG[z1 & 63] as i64;
    var rec: u64 = 0;
    rec |= if z0 != 0 && p0 < 32 { (1 as u64) << p0 } else { 0 };
    rec |= if z1 != 0 && p1 < 32 { (1 as u64) << p1 } else { 0 };
    return rec;
}

inline fn derive_session_key(prefix: u64, e_or_s: u64, s1: i64, s3: i64) -> u64 {
    var h: u64 = 0xcbf29ce484222325 ^ prefix;
    h = (h ^ e_or_s) * 0x100000001b3;
    h = (h ^ (s1 as u64)) * 0x100000001b3;
    h = (h ^ (s3 as u64)) * 0x100000001b3;
    h ^= h >> 33;
    h *= 0xff51afd7ed558ccd;
    h ^= h >> 33;
    return h;
}
