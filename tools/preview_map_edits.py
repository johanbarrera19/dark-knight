rows = {
    1: ("...P..t.....c..ts...T.....b.t....zc.t...s..T....b.t...z..c...t......T.E.", [9, 23]),
    2: ("...P.t.p..c.v..T......p.b..c....sT...bp....c.v...T........z.c....T....p.t.E.", [18, 53]),
    3: ("...P....t.T..cd...p.....Tb.v.c..p..t..T.....pb.v..c.T..d.p...b.c..T.d.p...p....T.B....p.", [21, 41]),
}
for k, (row, picks) in rows.items():
    chars = list(row)
    for p in picks:
        print(k, p, repr(chars[p]))
        chars[p] = "w"
    new = "".join(chars)
    print(k)
    print(new)
    print("len", len(row), len(new))
