namespace pqc_mceliece;

import std;
import .internal.pqc_mceliece_core;

struct McElieceParams {
    param_id: i64  = 0,
    n_bits:   i64  = 0,
    t_errors: i64  = 0,
    ct_bytes: i64  = 0,
    valid:    bool = false,
}

struct McElieceResult {
    ok:                bool = false,
    rc:                i64  = 0,
    implicit_rejected: bool = false,
    recovered_error:   u64  = 0,
    error_weight:      i64  = 0,
    encap_key:         u64  = 0,
    decap_key:         u64  = 0,
}

fn mceliece_diagnostic(rc: i64) -> const u8[:] {
    if rc == 0 { return "ok"; }
    if rc == 1 { return "unsupported Classic McEliece parameter set (1=348864, 2=460896, 3=6688128)"; }
    if rc == 2 { return "syndrome decoding or exact weight-t check failed: implicit rejection"; }
    return "unknown mceliece error";
}

inline fn params_for(param_id: i64) -> McElieceParams {
    if param_id == 1 { return McElieceParams { param_id: 1, n_bits: 3488, t_errors: 64, ct_bytes: 96, valid: true }; }
    if param_id == 2 { return McElieceParams { param_id: 2, n_bits: 4608, t_errors: 96, ct_bytes: 156, valid: true }; }
    if param_id == 3 { return McElieceParams { param_id: 3, n_bits: 6688, t_errors: 128, ct_bytes: 208, valid: true }; }
    return McElieceParams { .. };
}

// Compute GF(2^6) syndrome for error vector e_in, optionally tamper, decode and verify exact weight t=2
inline fn decode_syndrome(param_id: i64, e_in: u64, tamper_syn: bool) -> McElieceResult {
    let prm = params_for(param_id);
    if !prm.valid {
        return McElieceResult { ok: false, rc: 1, .. };
    }
    let e_vec = e_in & 0xFFFFFFFF;
    let s1_orig = pqc_mceliece_core::compute_s1(e_vec);
    let s3_orig = pqc_mceliece_core::compute_s3(e_vec);
    let k_enc = pqc_mceliece_core::derive_session_key(0x01, e_vec, s1_orig, s3_orig);

    let s1 = if tamper_syn { s1_orig ^ 1 } else { s1_orig };
    let s3 = s3_orig;

    let rec = pqc_mceliece_core::decode_t2(s1, s3);
    let wt = pqc_mceliece_core::popcount32(rec);
    let syn_ok = pqc_mceliece_core::compute_s1(rec) == s1 && pqc_mceliece_core::compute_s3(rec) == s3 && rec == e_vec;
    let target_t: i64 = 2;

    if wt != target_t || !syn_ok {
        let k_rej = pqc_mceliece_core::derive_session_key(0x00, 0x52454a454354, s1, s3);
        return McElieceResult {
            ok:                false,
            rc:                2,
            implicit_rejected: true,
            recovered_error:   0,
            error_weight:      wt,
            encap_key:         k_enc,
            decap_key:         k_rej,
        };
    }
    let k_dec = pqc_mceliece_core::derive_session_key(0x01, rec, s1, s3);
    return McElieceResult {
        ok:                true,
        rc:                0,
        implicit_rejected: false,
        recovered_error:   rec,
        error_weight:      wt,
        encap_key:         k_enc,
        decap_key:         k_dec,
    };
}
