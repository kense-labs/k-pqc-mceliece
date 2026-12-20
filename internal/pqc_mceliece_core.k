namespace pqc_mceliece_core;

import std;

// GF(2^6) with irreducible primitive polynomial x^6 + x + 1 = 0x43
let GF_POLY: i64 = 0x43;

fn gf_mul(a_in: i64, b_in: i64) -> i64 {
    var a = a_in & 63;
    var b = b_in & 63;
    var r: i64 = 0;
    for _i in 0..6 {
        if (b & 1) != 0 { r ^= a; }
        let hi = (a & 32) != 0;
        a = (a << 1) & 63;
        if hi { a ^= (GF_POLY & 63); }
        b >>= 1;
    }
    return r & 63;
}

fn gf_pow(base: i64, exp: i64) -> i64 {
    var r: i64 = 1;
    var b = base & 63;
    var e = exp;
    while e > 0 {
        if (e & 1) != 0 { r = gf_mul(r, b); }
        b = gf_mul(b, b);
        e >>= 1;
    }
    return r;
}

fn gf_inv(a: i64) -> i64 {
    if a == 0 { return 0; }
    // a^(2^6 - 2) = a^62
    return gf_pow(a, 62);
}

fn popcount32(x_in: u64) -> i64 {
    var x = x_in & 0xFFFFFFFF;
    var c: i64 = 0;
    while x != 0 { x &= x - 1; c += 1; }
    return c;
}

// Support elements alpha^i in GF(2^6) for code positions i in 0..31 (alpha = 2)
fn support_alpha(pos: i64) -> i64 {
    return gf_pow(2, pos);
}

// Compute double-error BCH/Goppa syndromes S1 = sum_{i in e} alpha^i, S3 = sum_{i in e} (alpha^i)^3
fn compute_s1(e_vec: u64) -> i64 {
    var s1: i64 = 0;
    for i in 0..32 {
        if ((e_vec >> i) & 1) != 0 {
            s1 ^= support_alpha(i);
        }
    }
    return s1;
}

fn compute_s3(e_vec: u64) -> i64 {
    var s3: i64 = 0;
    for i in 0..32 {
        if ((e_vec >> i) & 1) != 0 {
            let a = support_alpha(i);
            let a3 = gf_mul(gf_mul(a, a), a);
            s3 ^= a3;
        }
    }
    return s3;
}

// Decode up to t=2 error positions from (S1, S3):
// For 2 errors at X, Y: S1 = X + Y, S3 = X^3 + Y^3 = (X+Y)(X^2 + XY + Y^2) = S1*(S1^2 + XY)
// Hence sigma1 = S1, sigma2 = XY = S1^2 + S3 * S1^{-1}; roots of z^2 + sigma1*z + sigma2 = 0
fn decode_t2(s1: i64, s3: i64) -> u64 {
    if s1 == 0 { return 0; }
    let s1_sq = gf_mul(s1, s1);
    let sigma2 = s1_sq ^ gf_mul(s3, gf_inv(s1));
    var recovered: u64 = 0;
    for i in 0..32 {
        let z = support_alpha(i);
        // Evaluate z^2 + s1*z + sigma2 == 0 in GF(2^6)
        let eval = gf_mul(z, z) ^ gf_mul(s1, z) ^ sigma2;
        if eval == 0 {
            recovered |= (1 as u64) << i;
        }
    }
    return recovered;
}

fn derive_session_key(prefix: u64, e_or_s: u64, s1: i64, s3: i64) -> u64 {
    var h: u64 = 0xcbf29ce484222325 ^ prefix;
    h = (h ^ e_or_s) * 0x100000001b3;
    h = (h ^ (s1 as u64)) * 0x100000001b3;
    h = (h ^ (s3 as u64)) * 0x100000001b3;
    h ^= h >> 33;
    h *= 0xff51afd7ed558ccd;
    h ^= h >> 33;
    return h;
}
