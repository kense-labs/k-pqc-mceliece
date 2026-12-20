import std;
import pqc_mceliece from "..";

fn main() {
    // 01. Valid weight-2 error vectors decoded exactly over GF(2^6)
    let e1: u64 = (1 << 3) | (1 << 19);
    let r1 = pqc_mceliece::decode_syndrome(1, e1, false);
    assert(r1.ok && r1.rc == 0 && !r1.implicit_rejected);
    assert(r1.recovered_error == e1 && r1.error_weight == 2 && r1.encap_key == r1.decap_key);

    let e2: u64 = (1 << 0) | (1 << 31);
    let r2 = pqc_mceliece::decode_syndrome(3, e2, false);
    assert(r2.ok && r2.recovered_error == e2 && r2.encap_key == r2.decap_key);

    // 02. Wrong weight (weight=1 or weight=3) or tampered syndrome triggers implicit rejection
    let w1 = pqc_mceliece::decode_syndrome(1, 1 << 5, false);
    assert(!w1.ok && w1.rc == 2 && w1.implicit_rejected && w1.decap_key != w1.encap_key);
    assert(pqc_mceliece::mceliece_diagnostic(w1.rc) == "syndrome decoding or exact weight-t check failed: implicit rejection");

    let w3 = pqc_mceliece::decode_syndrome(2, (1 << 1) | (1 << 7) | (1 << 15), false);
    assert(!w3.ok && w3.rc == 2 && w3.implicit_rejected);

    let tam = pqc_mceliece::decode_syndrome(1, e1, true);
    assert(!tam.ok && tam.rc == 2 && tam.implicit_rejected && tam.decap_key != tam.encap_key);

    // 03. Invalid parameter set rejected
    let bad = pqc_mceliece::decode_syndrome(9, e1, false);
    assert(!bad.ok && bad.rc == 1);
    assert(pqc_mceliece::mceliece_diagnostic(99) == "unknown mceliece error");
    print("E2E OK");
}
