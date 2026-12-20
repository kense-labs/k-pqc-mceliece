import std;
import pqc_mceliece from "..";

fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}

fn main() {
    let vecs: u64[5] = [
        0,
        (1 << 4),
        (1 << 2) | (1 << 11),
        (1 << 1) | (1 << 8) | (1 << 20),
        (1 << 0) | (1 << 5) | (1 << 12) | (1 << 25),
    ];
    var idx: i64 = 0;
    for pid in 0..4 {
        let valid_p = pid >= 1 && pid <= 3;
        for wi in 0..5 {
            for tam in 0..2 {
                let res = pqc_mceliece::decode_syndrome(pid, vecs[wi], tam == 1);
                let exp = valid_p && wi == 2 && tam == 0;
                let post = if exp {
                    res.rc == 0 && !res.implicit_rejected && res.recovered_error == vecs[wi] && res.encap_key == res.decap_key
                } else if !valid_p {
                    res.rc == 1 && res.decap_key == 0
                } else {
                    res.rc == 2 && res.implicit_rejected && res.recovered_error == 0 && res.decap_key != res.encap_key
                };
                law(idx, exp, res.ok, post);
                idx += 1;
            }
        }
    }
}
