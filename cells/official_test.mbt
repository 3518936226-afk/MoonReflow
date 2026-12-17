///|
test "Unicode 17 grapheme vectors 1..32" {
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{d}"),
    [0, 1, 2],
    msg="UCD 17 line 27",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{308}\u{d}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 28",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{a}"),
    [0, 2],
    msg="UCD 17 line 29",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{308}\u{a}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 30",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{0}"),
    [0, 1, 2],
    msg="UCD 17 line 31",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{308}\u{0}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 32",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{94d}"),
    [0, 1, 2],
    msg="UCD 17 line 33",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{308}\u{94d}"),
    [0, 1, 3],
    msg="UCD 17 line 34",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{300}"),
    [0, 1, 2],
    msg="UCD 17 line 35",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{308}\u{300}"),
    [0, 1, 3],
    msg="UCD 17 line 36",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{200c}"),
    [0, 1, 2],
    msg="UCD 17 line 37",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{308}\u{200c}"),
    [0, 1, 3],
    msg="UCD 17 line 38",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{200d}"),
    [0, 1, 2],
    msg="UCD 17 line 39",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{308}\u{200d}"),
    [0, 1, 3],
    msg="UCD 17 line 40",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{1f1e6}"),
    [0, 1, 3],
    msg="UCD 17 line 41",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{308}\u{1f1e6}"),
    [0, 1, 2, 4],
    msg="UCD 17 line 42",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{6dd}"),
    [0, 1, 2],
    msg="UCD 17 line 43",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{308}\u{6dd}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 44",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{903}"),
    [0, 1, 2],
    msg="UCD 17 line 45",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{308}\u{903}"),
    [0, 1, 3],
    msg="UCD 17 line 46",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{1100}"),
    [0, 1, 2],
    msg="UCD 17 line 47",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{308}\u{1100}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 48",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{1160}"),
    [0, 1, 2],
    msg="UCD 17 line 49",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{308}\u{1160}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 50",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{11a8}"),
    [0, 1, 2],
    msg="UCD 17 line 51",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{308}\u{11a8}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 52",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{ac00}"),
    [0, 1, 2],
    msg="UCD 17 line 53",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{308}\u{ac00}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 54",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{ac01}"),
    [0, 1, 2],
    msg="UCD 17 line 55",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{308}\u{ac01}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 56",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{915}"),
    [0, 1, 2],
    msg="UCD 17 line 57",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{308}\u{915}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 58",
  )
}

///|
test "Unicode 17 grapheme vectors 33..64" {
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{a9}"),
    [0, 1, 2],
    msg="UCD 17 line 59",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{308}\u{a9}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 60",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{20}"),
    [0, 1, 2],
    msg="UCD 17 line 61",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{308}\u{20}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 62",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{378}"),
    [0, 1, 2],
    msg="UCD 17 line 63",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{308}\u{378}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 64",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{d}"),
    [0, 1, 2],
    msg="UCD 17 line 65",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{308}\u{d}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 66",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{a}"),
    [0, 1, 2],
    msg="UCD 17 line 67",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{308}\u{a}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 68",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{0}"),
    [0, 1, 2],
    msg="UCD 17 line 69",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{308}\u{0}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 70",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{94d}"),
    [0, 1, 2],
    msg="UCD 17 line 71",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{308}\u{94d}"),
    [0, 1, 3],
    msg="UCD 17 line 72",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{300}"),
    [0, 1, 2],
    msg="UCD 17 line 73",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{308}\u{300}"),
    [0, 1, 3],
    msg="UCD 17 line 74",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{200c}"),
    [0, 1, 2],
    msg="UCD 17 line 75",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{308}\u{200c}"),
    [0, 1, 3],
    msg="UCD 17 line 76",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{200d}"),
    [0, 1, 2],
    msg="UCD 17 line 77",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{308}\u{200d}"),
    [0, 1, 3],
    msg="UCD 17 line 78",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{1f1e6}"),
    [0, 1, 3],
    msg="UCD 17 line 79",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{308}\u{1f1e6}"),
    [0, 1, 2, 4],
    msg="UCD 17 line 80",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{6dd}"),
    [0, 1, 2],
    msg="UCD 17 line 81",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{308}\u{6dd}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 82",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{903}"),
    [0, 1, 2],
    msg="UCD 17 line 83",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{308}\u{903}"),
    [0, 1, 3],
    msg="UCD 17 line 84",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{1100}"),
    [0, 1, 2],
    msg="UCD 17 line 85",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{308}\u{1100}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 86",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{1160}"),
    [0, 1, 2],
    msg="UCD 17 line 87",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{308}\u{1160}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 88",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{11a8}"),
    [0, 1, 2],
    msg="UCD 17 line 89",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{308}\u{11a8}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 90",
  )
}

///|
test "Unicode 17 grapheme vectors 65..96" {
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{ac00}"),
    [0, 1, 2],
    msg="UCD 17 line 91",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{308}\u{ac00}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 92",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{ac01}"),
    [0, 1, 2],
    msg="UCD 17 line 93",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{308}\u{ac01}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 94",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{915}"),
    [0, 1, 2],
    msg="UCD 17 line 95",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{308}\u{915}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 96",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{a9}"),
    [0, 1, 2],
    msg="UCD 17 line 97",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{308}\u{a9}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 98",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{20}"),
    [0, 1, 2],
    msg="UCD 17 line 99",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{308}\u{20}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 100",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{378}"),
    [0, 1, 2],
    msg="UCD 17 line 101",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a}\u{308}\u{378}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 102",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{d}"),
    [0, 1, 2],
    msg="UCD 17 line 103",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{308}\u{d}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 104",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{a}"),
    [0, 1, 2],
    msg="UCD 17 line 105",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{308}\u{a}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 106",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{0}"),
    [0, 1, 2],
    msg="UCD 17 line 107",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{308}\u{0}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 108",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{94d}"),
    [0, 1, 2],
    msg="UCD 17 line 109",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{308}\u{94d}"),
    [0, 1, 3],
    msg="UCD 17 line 110",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{300}"),
    [0, 1, 2],
    msg="UCD 17 line 111",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{308}\u{300}"),
    [0, 1, 3],
    msg="UCD 17 line 112",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{200c}"),
    [0, 1, 2],
    msg="UCD 17 line 113",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{308}\u{200c}"),
    [0, 1, 3],
    msg="UCD 17 line 114",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{200d}"),
    [0, 1, 2],
    msg="UCD 17 line 115",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{308}\u{200d}"),
    [0, 1, 3],
    msg="UCD 17 line 116",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{1f1e6}"),
    [0, 1, 3],
    msg="UCD 17 line 117",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{308}\u{1f1e6}"),
    [0, 1, 2, 4],
    msg="UCD 17 line 118",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{6dd}"),
    [0, 1, 2],
    msg="UCD 17 line 119",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{308}\u{6dd}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 120",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{903}"),
    [0, 1, 2],
    msg="UCD 17 line 121",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{308}\u{903}"),
    [0, 1, 3],
    msg="UCD 17 line 122",
  )
}

///|
test "Unicode 17 grapheme vectors 97..128" {
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{1100}"),
    [0, 1, 2],
    msg="UCD 17 line 123",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{308}\u{1100}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 124",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{1160}"),
    [0, 1, 2],
    msg="UCD 17 line 125",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{308}\u{1160}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 126",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{11a8}"),
    [0, 1, 2],
    msg="UCD 17 line 127",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{308}\u{11a8}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 128",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{ac00}"),
    [0, 1, 2],
    msg="UCD 17 line 129",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{308}\u{ac00}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 130",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{ac01}"),
    [0, 1, 2],
    msg="UCD 17 line 131",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{308}\u{ac01}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 132",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{915}"),
    [0, 1, 2],
    msg="UCD 17 line 133",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{308}\u{915}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 134",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{a9}"),
    [0, 1, 2],
    msg="UCD 17 line 135",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{308}\u{a9}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 136",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{20}"),
    [0, 1, 2],
    msg="UCD 17 line 137",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{308}\u{20}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 138",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{378}"),
    [0, 1, 2],
    msg="UCD 17 line 139",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{0}\u{308}\u{378}"),
    [0, 1, 2, 3],
    msg="UCD 17 line 140",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{d}"),
    [0, 1, 2],
    msg="UCD 17 line 141",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{308}\u{d}"),
    [0, 2, 3],
    msg="UCD 17 line 142",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{a}"),
    [0, 1, 2],
    msg="UCD 17 line 143",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{308}\u{a}"),
    [0, 2, 3],
    msg="UCD 17 line 144",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{0}"),
    [0, 1, 2],
    msg="UCD 17 line 145",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{308}\u{0}"),
    [0, 2, 3],
    msg="UCD 17 line 146",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{94d}"),
    [0, 2],
    msg="UCD 17 line 147",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{308}\u{94d}"),
    [0, 3],
    msg="UCD 17 line 148",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{300}"),
    [0, 2],
    msg="UCD 17 line 149",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{308}\u{300}"),
    [0, 3],
    msg="UCD 17 line 150",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{200c}"),
    [0, 2],
    msg="UCD 17 line 151",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{308}\u{200c}"),
    [0, 3],
    msg="UCD 17 line 152",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{200d}"),
    [0, 2],
    msg="UCD 17 line 153",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{308}\u{200d}"),
    [0, 3],
    msg="UCD 17 line 154",
  )
}

///|
test "Unicode 17 grapheme vectors 129..160" {
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{1f1e6}"),
    [0, 1, 3],
    msg="UCD 17 line 155",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{308}\u{1f1e6}"),
    [0, 2, 4],
    msg="UCD 17 line 156",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{6dd}"),
    [0, 1, 2],
    msg="UCD 17 line 157",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{308}\u{6dd}"),
    [0, 2, 3],
    msg="UCD 17 line 158",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{903}"),
    [0, 2],
    msg="UCD 17 line 159",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{308}\u{903}"),
    [0, 3],
    msg="UCD 17 line 160",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{1100}"),
    [0, 1, 2],
    msg="UCD 17 line 161",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{308}\u{1100}"),
    [0, 2, 3],
    msg="UCD 17 line 162",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{1160}"),
    [0, 1, 2],
    msg="UCD 17 line 163",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{308}\u{1160}"),
    [0, 2, 3],
    msg="UCD 17 line 164",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{11a8}"),
    [0, 1, 2],
    msg="UCD 17 line 165",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{308}\u{11a8}"),
    [0, 2, 3],
    msg="UCD 17 line 166",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{ac00}"),
    [0, 1, 2],
    msg="UCD 17 line 167",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{308}\u{ac00}"),
    [0, 2, 3],
    msg="UCD 17 line 168",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{ac01}"),
    [0, 1, 2],
    msg="UCD 17 line 169",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{308}\u{ac01}"),
    [0, 2, 3],
    msg="UCD 17 line 170",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{915}"),
    [0, 1, 2],
    msg="UCD 17 line 171",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{308}\u{915}"),
    [0, 2, 3],
    msg="UCD 17 line 172",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{a9}"),
    [0, 1, 2],
    msg="UCD 17 line 173",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{308}\u{a9}"),
    [0, 2, 3],
    msg="UCD 17 line 174",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{20}"),
    [0, 1, 2],
    msg="UCD 17 line 175",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{308}\u{20}"),
    [0, 2, 3],
    msg="UCD 17 line 176",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{378}"),
    [0, 1, 2],
    msg="UCD 17 line 177",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{94d}\u{308}\u{378}"),
    [0, 2, 3],
    msg="UCD 17 line 178",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{d}"),
    [0, 1, 2],
    msg="UCD 17 line 179",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{308}\u{d}"),
    [0, 2, 3],
    msg="UCD 17 line 180",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{a}"),
    [0, 1, 2],
    msg="UCD 17 line 181",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{308}\u{a}"),
    [0, 2, 3],
    msg="UCD 17 line 182",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{0}"),
    [0, 1, 2],
    msg="UCD 17 line 183",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{308}\u{0}"),
    [0, 2, 3],
    msg="UCD 17 line 184",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{94d}"),
    [0, 2],
    msg="UCD 17 line 185",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{308}\u{94d}"),
    [0, 3],
    msg="UCD 17 line 186",
  )
}

///|
test "Unicode 17 grapheme vectors 161..192" {
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{300}"),
    [0, 2],
    msg="UCD 17 line 187",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{308}\u{300}"),
    [0, 3],
    msg="UCD 17 line 188",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{200c}"),
    [0, 2],
    msg="UCD 17 line 189",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{308}\u{200c}"),
    [0, 3],
    msg="UCD 17 line 190",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{200d}"),
    [0, 2],
    msg="UCD 17 line 191",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{308}\u{200d}"),
    [0, 3],
    msg="UCD 17 line 192",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{1f1e6}"),
    [0, 1, 3],
    msg="UCD 17 line 193",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{308}\u{1f1e6}"),
    [0, 2, 4],
    msg="UCD 17 line 194",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{6dd}"),
    [0, 1, 2],
    msg="UCD 17 line 195",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{308}\u{6dd}"),
    [0, 2, 3],
    msg="UCD 17 line 196",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{903}"),
    [0, 2],
    msg="UCD 17 line 197",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{308}\u{903}"),
    [0, 3],
    msg="UCD 17 line 198",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{1100}"),
    [0, 1, 2],
    msg="UCD 17 line 199",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{308}\u{1100}"),
    [0, 2, 3],
    msg="UCD 17 line 200",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{1160}"),
    [0, 1, 2],
    msg="UCD 17 line 201",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{308}\u{1160}"),
    [0, 2, 3],
    msg="UCD 17 line 202",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{11a8}"),
    [0, 1, 2],
    msg="UCD 17 line 203",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{308}\u{11a8}"),
    [0, 2, 3],
    msg="UCD 17 line 204",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{ac00}"),
    [0, 1, 2],
    msg="UCD 17 line 205",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{308}\u{ac00}"),
    [0, 2, 3],
    msg="UCD 17 line 206",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{ac01}"),
    [0, 1, 2],
    msg="UCD 17 line 207",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{308}\u{ac01}"),
    [0, 2, 3],
    msg="UCD 17 line 208",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{915}"),
    [0, 1, 2],
    msg="UCD 17 line 209",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{308}\u{915}"),
    [0, 2, 3],
    msg="UCD 17 line 210",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{a9}"),
    [0, 1, 2],
    msg="UCD 17 line 211",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{308}\u{a9}"),
    [0, 2, 3],
    msg="UCD 17 line 212",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{20}"),
    [0, 1, 2],
    msg="UCD 17 line 213",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{308}\u{20}"),
    [0, 2, 3],
    msg="UCD 17 line 214",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{378}"),
    [0, 1, 2],
    msg="UCD 17 line 215",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{300}\u{308}\u{378}"),
    [0, 2, 3],
    msg="UCD 17 line 216",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{d}"),
    [0, 1, 2],
    msg="UCD 17 line 217",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{308}\u{d}"),
    [0, 2, 3],
    msg="UCD 17 line 218",
  )
}

///|
test "Unicode 17 grapheme vectors 193..224" {
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{a}"),
    [0, 1, 2],
    msg="UCD 17 line 219",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{308}\u{a}"),
    [0, 2, 3],
    msg="UCD 17 line 220",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{0}"),
    [0, 1, 2],
    msg="UCD 17 line 221",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{308}\u{0}"),
    [0, 2, 3],
    msg="UCD 17 line 222",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{94d}"),
    [0, 2],
    msg="UCD 17 line 223",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{308}\u{94d}"),
    [0, 3],
    msg="UCD 17 line 224",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{300}"),
    [0, 2],
    msg="UCD 17 line 225",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{308}\u{300}"),
    [0, 3],
    msg="UCD 17 line 226",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{200c}"),
    [0, 2],
    msg="UCD 17 line 227",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{308}\u{200c}"),
    [0, 3],
    msg="UCD 17 line 228",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{200d}"),
    [0, 2],
    msg="UCD 17 line 229",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{308}\u{200d}"),
    [0, 3],
    msg="UCD 17 line 230",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{1f1e6}"),
    [0, 1, 3],
    msg="UCD 17 line 231",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{308}\u{1f1e6}"),
    [0, 2, 4],
    msg="UCD 17 line 232",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{6dd}"),
    [0, 1, 2],
    msg="UCD 17 line 233",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{308}\u{6dd}"),
    [0, 2, 3],
    msg="UCD 17 line 234",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{903}"),
    [0, 2],
    msg="UCD 17 line 235",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{308}\u{903}"),
    [0, 3],
    msg="UCD 17 line 236",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{1100}"),
    [0, 1, 2],
    msg="UCD 17 line 237",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{308}\u{1100}"),
    [0, 2, 3],
    msg="UCD 17 line 238",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{1160}"),
    [0, 1, 2],
    msg="UCD 17 line 239",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{308}\u{1160}"),
    [0, 2, 3],
    msg="UCD 17 line 240",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{11a8}"),
    [0, 1, 2],
    msg="UCD 17 line 241",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{308}\u{11a8}"),
    [0, 2, 3],
    msg="UCD 17 line 242",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{ac00}"),
    [0, 1, 2],
    msg="UCD 17 line 243",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{308}\u{ac00}"),
    [0, 2, 3],
    msg="UCD 17 line 244",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{ac01}"),
    [0, 1, 2],
    msg="UCD 17 line 245",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{308}\u{ac01}"),
    [0, 2, 3],
    msg="UCD 17 line 246",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{915}"),
    [0, 1, 2],
    msg="UCD 17 line 247",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{308}\u{915}"),
    [0, 2, 3],
    msg="UCD 17 line 248",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{a9}"),
    [0, 1, 2],
    msg="UCD 17 line 249",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{308}\u{a9}"),
    [0, 2, 3],
    msg="UCD 17 line 250",
  )
}

///|
test "Unicode 17 grapheme vectors 225..256" {
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{20}"),
    [0, 1, 2],
    msg="UCD 17 line 251",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{308}\u{20}"),
    [0, 2, 3],
    msg="UCD 17 line 252",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{378}"),
    [0, 1, 2],
    msg="UCD 17 line 253",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200c}\u{308}\u{378}"),
    [0, 2, 3],
    msg="UCD 17 line 254",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{d}"),
    [0, 1, 2],
    msg="UCD 17 line 255",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{308}\u{d}"),
    [0, 2, 3],
    msg="UCD 17 line 256",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{a}"),
    [0, 1, 2],
    msg="UCD 17 line 257",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{308}\u{a}"),
    [0, 2, 3],
    msg="UCD 17 line 258",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{0}"),
    [0, 1, 2],
    msg="UCD 17 line 259",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{308}\u{0}"),
    [0, 2, 3],
    msg="UCD 17 line 260",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{94d}"),
    [0, 2],
    msg="UCD 17 line 261",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{308}\u{94d}"),
    [0, 3],
    msg="UCD 17 line 262",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{300}"),
    [0, 2],
    msg="UCD 17 line 263",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{308}\u{300}"),
    [0, 3],
    msg="UCD 17 line 264",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{200c}"),
    [0, 2],
    msg="UCD 17 line 265",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{308}\u{200c}"),
    [0, 3],
    msg="UCD 17 line 266",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{200d}"),
    [0, 2],
    msg="UCD 17 line 267",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{308}\u{200d}"),
    [0, 3],
    msg="UCD 17 line 268",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{1f1e6}"),
    [0, 1, 3],
    msg="UCD 17 line 269",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{308}\u{1f1e6}"),
    [0, 2, 4],
    msg="UCD 17 line 270",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{6dd}"),
    [0, 1, 2],
    msg="UCD 17 line 271",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{308}\u{6dd}"),
    [0, 2, 3],
    msg="UCD 17 line 272",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{903}"),
    [0, 2],
    msg="UCD 17 line 273",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{308}\u{903}"),
    [0, 3],
    msg="UCD 17 line 274",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{1100}"),
    [0, 1, 2],
    msg="UCD 17 line 275",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{308}\u{1100}"),
    [0, 2, 3],
    msg="UCD 17 line 276",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{1160}"),
    [0, 1, 2],
    msg="UCD 17 line 277",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{308}\u{1160}"),
    [0, 2, 3],
    msg="UCD 17 line 278",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{11a8}"),
    [0, 1, 2],
    msg="UCD 17 line 279",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{308}\u{11a8}"),
    [0, 2, 3],
    msg="UCD 17 line 280",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{ac00}"),
    [0, 1, 2],
    msg="UCD 17 line 281",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{308}\u{ac00}"),
    [0, 2, 3],
    msg="UCD 17 line 282",
  )
}

///|
test "Unicode 17 grapheme vectors 257..288" {
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{ac01}"),
    [0, 1, 2],
    msg="UCD 17 line 283",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{308}\u{ac01}"),
    [0, 2, 3],
    msg="UCD 17 line 284",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{915}"),
    [0, 1, 2],
    msg="UCD 17 line 285",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{308}\u{915}"),
    [0, 2, 3],
    msg="UCD 17 line 286",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{a9}"),
    [0, 1, 2],
    msg="UCD 17 line 287",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{308}\u{a9}"),
    [0, 2, 3],
    msg="UCD 17 line 288",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{20}"),
    [0, 1, 2],
    msg="UCD 17 line 289",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{308}\u{20}"),
    [0, 2, 3],
    msg="UCD 17 line 290",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{378}"),
    [0, 1, 2],
    msg="UCD 17 line 291",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{200d}\u{308}\u{378}"),
    [0, 2, 3],
    msg="UCD 17 line 292",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{d}"),
    [0, 2, 3],
    msg="UCD 17 line 293",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{308}\u{d}"),
    [0, 3, 4],
    msg="UCD 17 line 294",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{a}"),
    [0, 2, 3],
    msg="UCD 17 line 295",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{308}\u{a}"),
    [0, 3, 4],
    msg="UCD 17 line 296",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{0}"),
    [0, 2, 3],
    msg="UCD 17 line 297",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{308}\u{0}"),
    [0, 3, 4],
    msg="UCD 17 line 298",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{94d}"),
    [0, 3],
    msg="UCD 17 line 299",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{308}\u{94d}"),
    [0, 4],
    msg="UCD 17 line 300",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{300}"),
    [0, 3],
    msg="UCD 17 line 301",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{308}\u{300}"),
    [0, 4],
    msg="UCD 17 line 302",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{200c}"),
    [0, 3],
    msg="UCD 17 line 303",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{308}\u{200c}"),
    [0, 4],
    msg="UCD 17 line 304",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{200d}"),
    [0, 3],
    msg="UCD 17 line 305",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{308}\u{200d}"),
    [0, 4],
    msg="UCD 17 line 306",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{1f1e6}"),
    [0, 4],
    msg="UCD 17 line 307",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{308}\u{1f1e6}"),
    [0, 3, 5],
    msg="UCD 17 line 308",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{6dd}"),
    [0, 2, 3],
    msg="UCD 17 line 309",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{308}\u{6dd}"),
    [0, 3, 4],
    msg="UCD 17 line 310",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{903}"),
    [0, 3],
    msg="UCD 17 line 311",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{308}\u{903}"),
    [0, 4],
    msg="UCD 17 line 312",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{1100}"),
    [0, 2, 3],
    msg="UCD 17 line 313",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{308}\u{1100}"),
    [0, 3, 4],
    msg="UCD 17 line 314",
  )
}

///|
test "Unicode 17 grapheme vectors 289..320" {
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{1160}"),
    [0, 2, 3],
    msg="UCD 17 line 315",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{308}\u{1160}"),
    [0, 3, 4],
    msg="UCD 17 line 316",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{11a8}"),
    [0, 2, 3],
    msg="UCD 17 line 317",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{308}\u{11a8}"),
    [0, 3, 4],
    msg="UCD 17 line 318",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{ac00}"),
    [0, 2, 3],
    msg="UCD 17 line 319",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{308}\u{ac00}"),
    [0, 3, 4],
    msg="UCD 17 line 320",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{ac01}"),
    [0, 2, 3],
    msg="UCD 17 line 321",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{308}\u{ac01}"),
    [0, 3, 4],
    msg="UCD 17 line 322",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{915}"),
    [0, 2, 3],
    msg="UCD 17 line 323",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{308}\u{915}"),
    [0, 3, 4],
    msg="UCD 17 line 324",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{a9}"),
    [0, 2, 3],
    msg="UCD 17 line 325",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{308}\u{a9}"),
    [0, 3, 4],
    msg="UCD 17 line 326",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{20}"),
    [0, 2, 3],
    msg="UCD 17 line 327",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{308}\u{20}"),
    [0, 3, 4],
    msg="UCD 17 line 328",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{378}"),
    [0, 2, 3],
    msg="UCD 17 line 329",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{308}\u{378}"),
    [0, 3, 4],
    msg="UCD 17 line 330",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{d}"),
    [0, 1, 2],
    msg="UCD 17 line 331",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{308}\u{d}"),
    [0, 2, 3],
    msg="UCD 17 line 332",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{a}"),
    [0, 1, 2],
    msg="UCD 17 line 333",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{308}\u{a}"),
    [0, 2, 3],
    msg="UCD 17 line 334",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{0}"),
    [0, 1, 2],
    msg="UCD 17 line 335",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{308}\u{0}"),
    [0, 2, 3],
    msg="UCD 17 line 336",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{94d}"),
    [0, 2],
    msg="UCD 17 line 337",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{308}\u{94d}"),
    [0, 3],
    msg="UCD 17 line 338",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{300}"),
    [0, 2],
    msg="UCD 17 line 339",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{308}\u{300}"),
    [0, 3],
    msg="UCD 17 line 340",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{200c}"),
    [0, 2],
    msg="UCD 17 line 341",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{308}\u{200c}"),
    [0, 3],
    msg="UCD 17 line 342",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{200d}"),
    [0, 2],
    msg="UCD 17 line 343",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{308}\u{200d}"),
    [0, 3],
    msg="UCD 17 line 344",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{1f1e6}"),
    [0, 3],
    msg="UCD 17 line 345",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{308}\u{1f1e6}"),
    [0, 2, 4],
    msg="UCD 17 line 346",
  )
}

///|
test "Unicode 17 grapheme vectors 321..352" {
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{6dd}"),
    [0, 2],
    msg="UCD 17 line 347",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{308}\u{6dd}"),
    [0, 2, 3],
    msg="UCD 17 line 348",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{903}"),
    [0, 2],
    msg="UCD 17 line 349",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{308}\u{903}"),
    [0, 3],
    msg="UCD 17 line 350",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{1100}"),
    [0, 2],
    msg="UCD 17 line 351",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{308}\u{1100}"),
    [0, 2, 3],
    msg="UCD 17 line 352",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{1160}"),
    [0, 2],
    msg="UCD 17 line 353",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{308}\u{1160}"),
    [0, 2, 3],
    msg="UCD 17 line 354",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{11a8}"),
    [0, 2],
    msg="UCD 17 line 355",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{308}\u{11a8}"),
    [0, 2, 3],
    msg="UCD 17 line 356",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{ac00}"),
    [0, 2],
    msg="UCD 17 line 357",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{308}\u{ac00}"),
    [0, 2, 3],
    msg="UCD 17 line 358",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{ac01}"),
    [0, 2],
    msg="UCD 17 line 359",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{308}\u{ac01}"),
    [0, 2, 3],
    msg="UCD 17 line 360",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{915}"),
    [0, 2],
    msg="UCD 17 line 361",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{308}\u{915}"),
    [0, 2, 3],
    msg="UCD 17 line 362",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{a9}"),
    [0, 2],
    msg="UCD 17 line 363",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{308}\u{a9}"),
    [0, 2, 3],
    msg="UCD 17 line 364",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{20}"),
    [0, 2],
    msg="UCD 17 line 365",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{308}\u{20}"),
    [0, 2, 3],
    msg="UCD 17 line 366",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{378}"),
    [0, 2],
    msg="UCD 17 line 367",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{6dd}\u{308}\u{378}"),
    [0, 2, 3],
    msg="UCD 17 line 368",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{d}"),
    [0, 1, 2],
    msg="UCD 17 line 369",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{308}\u{d}"),
    [0, 2, 3],
    msg="UCD 17 line 370",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{a}"),
    [0, 1, 2],
    msg="UCD 17 line 371",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{308}\u{a}"),
    [0, 2, 3],
    msg="UCD 17 line 372",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{0}"),
    [0, 1, 2],
    msg="UCD 17 line 373",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{308}\u{0}"),
    [0, 2, 3],
    msg="UCD 17 line 374",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{94d}"),
    [0, 2],
    msg="UCD 17 line 375",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{308}\u{94d}"),
    [0, 3],
    msg="UCD 17 line 376",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{300}"),
    [0, 2],
    msg="UCD 17 line 377",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{308}\u{300}"),
    [0, 3],
    msg="UCD 17 line 378",
  )
}

///|
test "Unicode 17 grapheme vectors 353..384" {
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{200c}"),
    [0, 2],
    msg="UCD 17 line 379",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{308}\u{200c}"),
    [0, 3],
    msg="UCD 17 line 380",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{200d}"),
    [0, 2],
    msg="UCD 17 line 381",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{308}\u{200d}"),
    [0, 3],
    msg="UCD 17 line 382",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{1f1e6}"),
    [0, 1, 3],
    msg="UCD 17 line 383",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{308}\u{1f1e6}"),
    [0, 2, 4],
    msg="UCD 17 line 384",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{6dd}"),
    [0, 1, 2],
    msg="UCD 17 line 385",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{308}\u{6dd}"),
    [0, 2, 3],
    msg="UCD 17 line 386",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{903}"),
    [0, 2],
    msg="UCD 17 line 387",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{308}\u{903}"),
    [0, 3],
    msg="UCD 17 line 388",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{1100}"),
    [0, 1, 2],
    msg="UCD 17 line 389",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{308}\u{1100}"),
    [0, 2, 3],
    msg="UCD 17 line 390",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{1160}"),
    [0, 1, 2],
    msg="UCD 17 line 391",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{308}\u{1160}"),
    [0, 2, 3],
    msg="UCD 17 line 392",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{11a8}"),
    [0, 1, 2],
    msg="UCD 17 line 393",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{308}\u{11a8}"),
    [0, 2, 3],
    msg="UCD 17 line 394",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{ac00}"),
    [0, 1, 2],
    msg="UCD 17 line 395",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{308}\u{ac00}"),
    [0, 2, 3],
    msg="UCD 17 line 396",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{ac01}"),
    [0, 1, 2],
    msg="UCD 17 line 397",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{308}\u{ac01}"),
    [0, 2, 3],
    msg="UCD 17 line 398",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{915}"),
    [0, 1, 2],
    msg="UCD 17 line 399",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{308}\u{915}"),
    [0, 2, 3],
    msg="UCD 17 line 400",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{a9}"),
    [0, 1, 2],
    msg="UCD 17 line 401",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{308}\u{a9}"),
    [0, 2, 3],
    msg="UCD 17 line 402",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{20}"),
    [0, 1, 2],
    msg="UCD 17 line 403",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{308}\u{20}"),
    [0, 2, 3],
    msg="UCD 17 line 404",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{378}"),
    [0, 1, 2],
    msg="UCD 17 line 405",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{903}\u{308}\u{378}"),
    [0, 2, 3],
    msg="UCD 17 line 406",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{d}"),
    [0, 1, 2],
    msg="UCD 17 line 407",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{308}\u{d}"),
    [0, 2, 3],
    msg="UCD 17 line 408",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{a}"),
    [0, 1, 2],
    msg="UCD 17 line 409",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{308}\u{a}"),
    [0, 2, 3],
    msg="UCD 17 line 410",
  )
}

///|
test "Unicode 17 grapheme vectors 385..416" {
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{0}"),
    [0, 1, 2],
    msg="UCD 17 line 411",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{308}\u{0}"),
    [0, 2, 3],
    msg="UCD 17 line 412",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{94d}"),
    [0, 2],
    msg="UCD 17 line 413",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{308}\u{94d}"),
    [0, 3],
    msg="UCD 17 line 414",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{300}"),
    [0, 2],
    msg="UCD 17 line 415",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{308}\u{300}"),
    [0, 3],
    msg="UCD 17 line 416",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{200c}"),
    [0, 2],
    msg="UCD 17 line 417",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{308}\u{200c}"),
    [0, 3],
    msg="UCD 17 line 418",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{200d}"),
    [0, 2],
    msg="UCD 17 line 419",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{308}\u{200d}"),
    [0, 3],
    msg="UCD 17 line 420",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{1f1e6}"),
    [0, 1, 3],
    msg="UCD 17 line 421",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{308}\u{1f1e6}"),
    [0, 2, 4],
    msg="UCD 17 line 422",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{6dd}"),
    [0, 1, 2],
    msg="UCD 17 line 423",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{308}\u{6dd}"),
    [0, 2, 3],
    msg="UCD 17 line 424",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{903}"),
    [0, 2],
    msg="UCD 17 line 425",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{308}\u{903}"),
    [0, 3],
    msg="UCD 17 line 426",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{1100}"),
    [0, 2],
    msg="UCD 17 line 427",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{308}\u{1100}"),
    [0, 2, 3],
    msg="UCD 17 line 428",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{1160}"),
    [0, 2],
    msg="UCD 17 line 429",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{308}\u{1160}"),
    [0, 2, 3],
    msg="UCD 17 line 430",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{11a8}"),
    [0, 1, 2],
    msg="UCD 17 line 431",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{308}\u{11a8}"),
    [0, 2, 3],
    msg="UCD 17 line 432",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{ac00}"),
    [0, 2],
    msg="UCD 17 line 433",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{308}\u{ac00}"),
    [0, 2, 3],
    msg="UCD 17 line 434",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{ac01}"),
    [0, 2],
    msg="UCD 17 line 435",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{308}\u{ac01}"),
    [0, 2, 3],
    msg="UCD 17 line 436",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{915}"),
    [0, 1, 2],
    msg="UCD 17 line 437",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{308}\u{915}"),
    [0, 2, 3],
    msg="UCD 17 line 438",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{a9}"),
    [0, 1, 2],
    msg="UCD 17 line 439",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{308}\u{a9}"),
    [0, 2, 3],
    msg="UCD 17 line 440",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{20}"),
    [0, 1, 2],
    msg="UCD 17 line 441",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{308}\u{20}"),
    [0, 2, 3],
    msg="UCD 17 line 442",
  )
}

///|
test "Unicode 17 grapheme vectors 417..448" {
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{378}"),
    [0, 1, 2],
    msg="UCD 17 line 443",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{308}\u{378}"),
    [0, 2, 3],
    msg="UCD 17 line 444",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{d}"),
    [0, 1, 2],
    msg="UCD 17 line 445",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{308}\u{d}"),
    [0, 2, 3],
    msg="UCD 17 line 446",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{a}"),
    [0, 1, 2],
    msg="UCD 17 line 447",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{308}\u{a}"),
    [0, 2, 3],
    msg="UCD 17 line 448",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{0}"),
    [0, 1, 2],
    msg="UCD 17 line 449",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{308}\u{0}"),
    [0, 2, 3],
    msg="UCD 17 line 450",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{94d}"),
    [0, 2],
    msg="UCD 17 line 451",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{308}\u{94d}"),
    [0, 3],
    msg="UCD 17 line 452",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{300}"),
    [0, 2],
    msg="UCD 17 line 453",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{308}\u{300}"),
    [0, 3],
    msg="UCD 17 line 454",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{200c}"),
    [0, 2],
    msg="UCD 17 line 455",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{308}\u{200c}"),
    [0, 3],
    msg="UCD 17 line 456",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{200d}"),
    [0, 2],
    msg="UCD 17 line 457",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{308}\u{200d}"),
    [0, 3],
    msg="UCD 17 line 458",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{1f1e6}"),
    [0, 1, 3],
    msg="UCD 17 line 459",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{308}\u{1f1e6}"),
    [0, 2, 4],
    msg="UCD 17 line 460",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{6dd}"),
    [0, 1, 2],
    msg="UCD 17 line 461",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{308}\u{6dd}"),
    [0, 2, 3],
    msg="UCD 17 line 462",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{903}"),
    [0, 2],
    msg="UCD 17 line 463",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{308}\u{903}"),
    [0, 3],
    msg="UCD 17 line 464",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{1100}"),
    [0, 1, 2],
    msg="UCD 17 line 465",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{308}\u{1100}"),
    [0, 2, 3],
    msg="UCD 17 line 466",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{1160}"),
    [0, 2],
    msg="UCD 17 line 467",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{308}\u{1160}"),
    [0, 2, 3],
    msg="UCD 17 line 468",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{11a8}"),
    [0, 2],
    msg="UCD 17 line 469",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{308}\u{11a8}"),
    [0, 2, 3],
    msg="UCD 17 line 470",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{ac00}"),
    [0, 1, 2],
    msg="UCD 17 line 471",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{308}\u{ac00}"),
    [0, 2, 3],
    msg="UCD 17 line 472",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{ac01}"),
    [0, 1, 2],
    msg="UCD 17 line 473",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{308}\u{ac01}"),
    [0, 2, 3],
    msg="UCD 17 line 474",
  )
}

///|
test "Unicode 17 grapheme vectors 449..480" {
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{915}"),
    [0, 1, 2],
    msg="UCD 17 line 475",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{308}\u{915}"),
    [0, 2, 3],
    msg="UCD 17 line 476",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{a9}"),
    [0, 1, 2],
    msg="UCD 17 line 477",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{308}\u{a9}"),
    [0, 2, 3],
    msg="UCD 17 line 478",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{20}"),
    [0, 1, 2],
    msg="UCD 17 line 479",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{308}\u{20}"),
    [0, 2, 3],
    msg="UCD 17 line 480",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{378}"),
    [0, 1, 2],
    msg="UCD 17 line 481",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1160}\u{308}\u{378}"),
    [0, 2, 3],
    msg="UCD 17 line 482",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{d}"),
    [0, 1, 2],
    msg="UCD 17 line 483",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{308}\u{d}"),
    [0, 2, 3],
    msg="UCD 17 line 484",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{a}"),
    [0, 1, 2],
    msg="UCD 17 line 485",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{308}\u{a}"),
    [0, 2, 3],
    msg="UCD 17 line 486",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{0}"),
    [0, 1, 2],
    msg="UCD 17 line 487",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{308}\u{0}"),
    [0, 2, 3],
    msg="UCD 17 line 488",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{94d}"),
    [0, 2],
    msg="UCD 17 line 489",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{308}\u{94d}"),
    [0, 3],
    msg="UCD 17 line 490",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{300}"),
    [0, 2],
    msg="UCD 17 line 491",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{308}\u{300}"),
    [0, 3],
    msg="UCD 17 line 492",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{200c}"),
    [0, 2],
    msg="UCD 17 line 493",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{308}\u{200c}"),
    [0, 3],
    msg="UCD 17 line 494",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{200d}"),
    [0, 2],
    msg="UCD 17 line 495",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{308}\u{200d}"),
    [0, 3],
    msg="UCD 17 line 496",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{1f1e6}"),
    [0, 1, 3],
    msg="UCD 17 line 497",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{308}\u{1f1e6}"),
    [0, 2, 4],
    msg="UCD 17 line 498",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{6dd}"),
    [0, 1, 2],
    msg="UCD 17 line 499",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{308}\u{6dd}"),
    [0, 2, 3],
    msg="UCD 17 line 500",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{903}"),
    [0, 2],
    msg="UCD 17 line 501",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{308}\u{903}"),
    [0, 3],
    msg="UCD 17 line 502",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{1100}"),
    [0, 1, 2],
    msg="UCD 17 line 503",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{308}\u{1100}"),
    [0, 2, 3],
    msg="UCD 17 line 504",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{1160}"),
    [0, 1, 2],
    msg="UCD 17 line 505",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{308}\u{1160}"),
    [0, 2, 3],
    msg="UCD 17 line 506",
  )
}

///|
test "Unicode 17 grapheme vectors 481..512" {
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{11a8}"),
    [0, 2],
    msg="UCD 17 line 507",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{308}\u{11a8}"),
    [0, 2, 3],
    msg="UCD 17 line 508",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{ac00}"),
    [0, 1, 2],
    msg="UCD 17 line 509",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{308}\u{ac00}"),
    [0, 2, 3],
    msg="UCD 17 line 510",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{ac01}"),
    [0, 1, 2],
    msg="UCD 17 line 511",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{308}\u{ac01}"),
    [0, 2, 3],
    msg="UCD 17 line 512",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{915}"),
    [0, 1, 2],
    msg="UCD 17 line 513",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{308}\u{915}"),
    [0, 2, 3],
    msg="UCD 17 line 514",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{a9}"),
    [0, 1, 2],
    msg="UCD 17 line 515",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{308}\u{a9}"),
    [0, 2, 3],
    msg="UCD 17 line 516",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{20}"),
    [0, 1, 2],
    msg="UCD 17 line 517",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{308}\u{20}"),
    [0, 2, 3],
    msg="UCD 17 line 518",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{378}"),
    [0, 1, 2],
    msg="UCD 17 line 519",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{11a8}\u{308}\u{378}"),
    [0, 2, 3],
    msg="UCD 17 line 520",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{d}"),
    [0, 1, 2],
    msg="UCD 17 line 521",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{308}\u{d}"),
    [0, 2, 3],
    msg="UCD 17 line 522",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{a}"),
    [0, 1, 2],
    msg="UCD 17 line 523",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{308}\u{a}"),
    [0, 2, 3],
    msg="UCD 17 line 524",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{0}"),
    [0, 1, 2],
    msg="UCD 17 line 525",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{308}\u{0}"),
    [0, 2, 3],
    msg="UCD 17 line 526",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{94d}"),
    [0, 2],
    msg="UCD 17 line 527",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{308}\u{94d}"),
    [0, 3],
    msg="UCD 17 line 528",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{300}"),
    [0, 2],
    msg="UCD 17 line 529",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{308}\u{300}"),
    [0, 3],
    msg="UCD 17 line 530",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{200c}"),
    [0, 2],
    msg="UCD 17 line 531",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{308}\u{200c}"),
    [0, 3],
    msg="UCD 17 line 532",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{200d}"),
    [0, 2],
    msg="UCD 17 line 533",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{308}\u{200d}"),
    [0, 3],
    msg="UCD 17 line 534",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{1f1e6}"),
    [0, 1, 3],
    msg="UCD 17 line 535",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{308}\u{1f1e6}"),
    [0, 2, 4],
    msg="UCD 17 line 536",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{6dd}"),
    [0, 1, 2],
    msg="UCD 17 line 537",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{308}\u{6dd}"),
    [0, 2, 3],
    msg="UCD 17 line 538",
  )
}

///|
test "Unicode 17 grapheme vectors 513..544" {
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{903}"),
    [0, 2],
    msg="UCD 17 line 539",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{308}\u{903}"),
    [0, 3],
    msg="UCD 17 line 540",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{1100}"),
    [0, 1, 2],
    msg="UCD 17 line 541",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{308}\u{1100}"),
    [0, 2, 3],
    msg="UCD 17 line 542",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{1160}"),
    [0, 2],
    msg="UCD 17 line 543",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{308}\u{1160}"),
    [0, 2, 3],
    msg="UCD 17 line 544",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{11a8}"),
    [0, 2],
    msg="UCD 17 line 545",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{308}\u{11a8}"),
    [0, 2, 3],
    msg="UCD 17 line 546",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{ac00}"),
    [0, 1, 2],
    msg="UCD 17 line 547",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{308}\u{ac00}"),
    [0, 2, 3],
    msg="UCD 17 line 548",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{ac01}"),
    [0, 1, 2],
    msg="UCD 17 line 549",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{308}\u{ac01}"),
    [0, 2, 3],
    msg="UCD 17 line 550",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{915}"),
    [0, 1, 2],
    msg="UCD 17 line 551",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{308}\u{915}"),
    [0, 2, 3],
    msg="UCD 17 line 552",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{a9}"),
    [0, 1, 2],
    msg="UCD 17 line 553",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{308}\u{a9}"),
    [0, 2, 3],
    msg="UCD 17 line 554",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{20}"),
    [0, 1, 2],
    msg="UCD 17 line 555",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{308}\u{20}"),
    [0, 2, 3],
    msg="UCD 17 line 556",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{378}"),
    [0, 1, 2],
    msg="UCD 17 line 557",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{308}\u{378}"),
    [0, 2, 3],
    msg="UCD 17 line 558",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{d}"),
    [0, 1, 2],
    msg="UCD 17 line 559",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{308}\u{d}"),
    [0, 2, 3],
    msg="UCD 17 line 560",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{a}"),
    [0, 1, 2],
    msg="UCD 17 line 561",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{308}\u{a}"),
    [0, 2, 3],
    msg="UCD 17 line 562",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{0}"),
    [0, 1, 2],
    msg="UCD 17 line 563",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{308}\u{0}"),
    [0, 2, 3],
    msg="UCD 17 line 564",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{94d}"),
    [0, 2],
    msg="UCD 17 line 565",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{308}\u{94d}"),
    [0, 3],
    msg="UCD 17 line 566",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{300}"),
    [0, 2],
    msg="UCD 17 line 567",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{308}\u{300}"),
    [0, 3],
    msg="UCD 17 line 568",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{200c}"),
    [0, 2],
    msg="UCD 17 line 569",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{308}\u{200c}"),
    [0, 3],
    msg="UCD 17 line 570",
  )
}

///|
test "Unicode 17 grapheme vectors 545..576" {
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{200d}"),
    [0, 2],
    msg="UCD 17 line 571",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{308}\u{200d}"),
    [0, 3],
    msg="UCD 17 line 572",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{1f1e6}"),
    [0, 1, 3],
    msg="UCD 17 line 573",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{308}\u{1f1e6}"),
    [0, 2, 4],
    msg="UCD 17 line 574",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{6dd}"),
    [0, 1, 2],
    msg="UCD 17 line 575",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{308}\u{6dd}"),
    [0, 2, 3],
    msg="UCD 17 line 576",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{903}"),
    [0, 2],
    msg="UCD 17 line 577",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{308}\u{903}"),
    [0, 3],
    msg="UCD 17 line 578",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{1100}"),
    [0, 1, 2],
    msg="UCD 17 line 579",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{308}\u{1100}"),
    [0, 2, 3],
    msg="UCD 17 line 580",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{1160}"),
    [0, 1, 2],
    msg="UCD 17 line 581",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{308}\u{1160}"),
    [0, 2, 3],
    msg="UCD 17 line 582",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{11a8}"),
    [0, 2],
    msg="UCD 17 line 583",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{308}\u{11a8}"),
    [0, 2, 3],
    msg="UCD 17 line 584",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{ac00}"),
    [0, 1, 2],
    msg="UCD 17 line 585",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{308}\u{ac00}"),
    [0, 2, 3],
    msg="UCD 17 line 586",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{ac01}"),
    [0, 1, 2],
    msg="UCD 17 line 587",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{308}\u{ac01}"),
    [0, 2, 3],
    msg="UCD 17 line 588",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{915}"),
    [0, 1, 2],
    msg="UCD 17 line 589",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{308}\u{915}"),
    [0, 2, 3],
    msg="UCD 17 line 590",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{a9}"),
    [0, 1, 2],
    msg="UCD 17 line 591",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{308}\u{a9}"),
    [0, 2, 3],
    msg="UCD 17 line 592",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{20}"),
    [0, 1, 2],
    msg="UCD 17 line 593",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{308}\u{20}"),
    [0, 2, 3],
    msg="UCD 17 line 594",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{378}"),
    [0, 1, 2],
    msg="UCD 17 line 595",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{308}\u{378}"),
    [0, 2, 3],
    msg="UCD 17 line 596",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{d}"),
    [0, 1, 2],
    msg="UCD 17 line 597",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{308}\u{d}"),
    [0, 2, 3],
    msg="UCD 17 line 598",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{a}"),
    [0, 1, 2],
    msg="UCD 17 line 599",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{308}\u{a}"),
    [0, 2, 3],
    msg="UCD 17 line 600",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{0}"),
    [0, 1, 2],
    msg="UCD 17 line 601",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{308}\u{0}"),
    [0, 2, 3],
    msg="UCD 17 line 602",
  )
}

///|
test "Unicode 17 grapheme vectors 577..608" {
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{94d}"),
    [0, 2],
    msg="UCD 17 line 603",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{308}\u{94d}"),
    [0, 3],
    msg="UCD 17 line 604",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{300}"),
    [0, 2],
    msg="UCD 17 line 605",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{308}\u{300}"),
    [0, 3],
    msg="UCD 17 line 606",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{200c}"),
    [0, 2],
    msg="UCD 17 line 607",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{308}\u{200c}"),
    [0, 3],
    msg="UCD 17 line 608",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{200d}"),
    [0, 2],
    msg="UCD 17 line 609",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{308}\u{200d}"),
    [0, 3],
    msg="UCD 17 line 610",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{1f1e6}"),
    [0, 1, 3],
    msg="UCD 17 line 611",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{308}\u{1f1e6}"),
    [0, 2, 4],
    msg="UCD 17 line 612",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{6dd}"),
    [0, 1, 2],
    msg="UCD 17 line 613",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{308}\u{6dd}"),
    [0, 2, 3],
    msg="UCD 17 line 614",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{903}"),
    [0, 2],
    msg="UCD 17 line 615",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{308}\u{903}"),
    [0, 3],
    msg="UCD 17 line 616",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{1100}"),
    [0, 1, 2],
    msg="UCD 17 line 617",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{308}\u{1100}"),
    [0, 2, 3],
    msg="UCD 17 line 618",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{1160}"),
    [0, 1, 2],
    msg="UCD 17 line 619",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{308}\u{1160}"),
    [0, 2, 3],
    msg="UCD 17 line 620",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{11a8}"),
    [0, 1, 2],
    msg="UCD 17 line 621",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{308}\u{11a8}"),
    [0, 2, 3],
    msg="UCD 17 line 622",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{ac00}"),
    [0, 1, 2],
    msg="UCD 17 line 623",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{308}\u{ac00}"),
    [0, 2, 3],
    msg="UCD 17 line 624",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{ac01}"),
    [0, 1, 2],
    msg="UCD 17 line 625",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{308}\u{ac01}"),
    [0, 2, 3],
    msg="UCD 17 line 626",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{915}"),
    [0, 1, 2],
    msg="UCD 17 line 627",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{308}\u{915}"),
    [0, 2, 3],
    msg="UCD 17 line 628",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{a9}"),
    [0, 1, 2],
    msg="UCD 17 line 629",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{308}\u{a9}"),
    [0, 2, 3],
    msg="UCD 17 line 630",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{20}"),
    [0, 1, 2],
    msg="UCD 17 line 631",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{308}\u{20}"),
    [0, 2, 3],
    msg="UCD 17 line 632",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{378}"),
    [0, 1, 2],
    msg="UCD 17 line 633",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{308}\u{378}"),
    [0, 2, 3],
    msg="UCD 17 line 634",
  )
}

///|
test "Unicode 17 grapheme vectors 609..640" {
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{d}"),
    [0, 1, 2],
    msg="UCD 17 line 635",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{308}\u{d}"),
    [0, 2, 3],
    msg="UCD 17 line 636",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{a}"),
    [0, 1, 2],
    msg="UCD 17 line 637",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{308}\u{a}"),
    [0, 2, 3],
    msg="UCD 17 line 638",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{0}"),
    [0, 1, 2],
    msg="UCD 17 line 639",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{308}\u{0}"),
    [0, 2, 3],
    msg="UCD 17 line 640",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{94d}"),
    [0, 2],
    msg="UCD 17 line 641",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{308}\u{94d}"),
    [0, 3],
    msg="UCD 17 line 642",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{300}"),
    [0, 2],
    msg="UCD 17 line 643",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{308}\u{300}"),
    [0, 3],
    msg="UCD 17 line 644",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{200c}"),
    [0, 2],
    msg="UCD 17 line 645",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{308}\u{200c}"),
    [0, 3],
    msg="UCD 17 line 646",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{200d}"),
    [0, 2],
    msg="UCD 17 line 647",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{308}\u{200d}"),
    [0, 3],
    msg="UCD 17 line 648",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{1f1e6}"),
    [0, 1, 3],
    msg="UCD 17 line 649",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{308}\u{1f1e6}"),
    [0, 2, 4],
    msg="UCD 17 line 650",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{6dd}"),
    [0, 1, 2],
    msg="UCD 17 line 651",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{308}\u{6dd}"),
    [0, 2, 3],
    msg="UCD 17 line 652",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{903}"),
    [0, 2],
    msg="UCD 17 line 653",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{308}\u{903}"),
    [0, 3],
    msg="UCD 17 line 654",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{1100}"),
    [0, 1, 2],
    msg="UCD 17 line 655",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{308}\u{1100}"),
    [0, 2, 3],
    msg="UCD 17 line 656",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{1160}"),
    [0, 1, 2],
    msg="UCD 17 line 657",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{308}\u{1160}"),
    [0, 2, 3],
    msg="UCD 17 line 658",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{11a8}"),
    [0, 1, 2],
    msg="UCD 17 line 659",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{308}\u{11a8}"),
    [0, 2, 3],
    msg="UCD 17 line 660",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{ac00}"),
    [0, 1, 2],
    msg="UCD 17 line 661",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{308}\u{ac00}"),
    [0, 2, 3],
    msg="UCD 17 line 662",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{ac01}"),
    [0, 1, 2],
    msg="UCD 17 line 663",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{308}\u{ac01}"),
    [0, 2, 3],
    msg="UCD 17 line 664",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{915}"),
    [0, 1, 2],
    msg="UCD 17 line 665",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{308}\u{915}"),
    [0, 2, 3],
    msg="UCD 17 line 666",
  )
}

///|
test "Unicode 17 grapheme vectors 641..672" {
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{a9}"),
    [0, 1, 2],
    msg="UCD 17 line 667",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{308}\u{a9}"),
    [0, 2, 3],
    msg="UCD 17 line 668",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{20}"),
    [0, 1, 2],
    msg="UCD 17 line 669",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{308}\u{20}"),
    [0, 2, 3],
    msg="UCD 17 line 670",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{378}"),
    [0, 1, 2],
    msg="UCD 17 line 671",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{a9}\u{308}\u{378}"),
    [0, 2, 3],
    msg="UCD 17 line 672",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{d}"),
    [0, 1, 2],
    msg="UCD 17 line 673",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{308}\u{d}"),
    [0, 2, 3],
    msg="UCD 17 line 674",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{a}"),
    [0, 1, 2],
    msg="UCD 17 line 675",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{308}\u{a}"),
    [0, 2, 3],
    msg="UCD 17 line 676",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{0}"),
    [0, 1, 2],
    msg="UCD 17 line 677",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{308}\u{0}"),
    [0, 2, 3],
    msg="UCD 17 line 678",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{94d}"),
    [0, 2],
    msg="UCD 17 line 679",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{308}\u{94d}"),
    [0, 3],
    msg="UCD 17 line 680",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{300}"),
    [0, 2],
    msg="UCD 17 line 681",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{308}\u{300}"),
    [0, 3],
    msg="UCD 17 line 682",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{200c}"),
    [0, 2],
    msg="UCD 17 line 683",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{308}\u{200c}"),
    [0, 3],
    msg="UCD 17 line 684",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{200d}"),
    [0, 2],
    msg="UCD 17 line 685",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{308}\u{200d}"),
    [0, 3],
    msg="UCD 17 line 686",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{1f1e6}"),
    [0, 1, 3],
    msg="UCD 17 line 687",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{308}\u{1f1e6}"),
    [0, 2, 4],
    msg="UCD 17 line 688",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{6dd}"),
    [0, 1, 2],
    msg="UCD 17 line 689",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{308}\u{6dd}"),
    [0, 2, 3],
    msg="UCD 17 line 690",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{903}"),
    [0, 2],
    msg="UCD 17 line 691",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{308}\u{903}"),
    [0, 3],
    msg="UCD 17 line 692",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{1100}"),
    [0, 1, 2],
    msg="UCD 17 line 693",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{308}\u{1100}"),
    [0, 2, 3],
    msg="UCD 17 line 694",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{1160}"),
    [0, 1, 2],
    msg="UCD 17 line 695",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{308}\u{1160}"),
    [0, 2, 3],
    msg="UCD 17 line 696",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{11a8}"),
    [0, 1, 2],
    msg="UCD 17 line 697",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{308}\u{11a8}"),
    [0, 2, 3],
    msg="UCD 17 line 698",
  )
}

///|
test "Unicode 17 grapheme vectors 673..704" {
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{ac00}"),
    [0, 1, 2],
    msg="UCD 17 line 699",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{308}\u{ac00}"),
    [0, 2, 3],
    msg="UCD 17 line 700",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{ac01}"),
    [0, 1, 2],
    msg="UCD 17 line 701",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{308}\u{ac01}"),
    [0, 2, 3],
    msg="UCD 17 line 702",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{915}"),
    [0, 1, 2],
    msg="UCD 17 line 703",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{308}\u{915}"),
    [0, 2, 3],
    msg="UCD 17 line 704",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{a9}"),
    [0, 1, 2],
    msg="UCD 17 line 705",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{308}\u{a9}"),
    [0, 2, 3],
    msg="UCD 17 line 706",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{20}"),
    [0, 1, 2],
    msg="UCD 17 line 707",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{308}\u{20}"),
    [0, 2, 3],
    msg="UCD 17 line 708",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{378}"),
    [0, 1, 2],
    msg="UCD 17 line 709",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{308}\u{378}"),
    [0, 2, 3],
    msg="UCD 17 line 710",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{d}"),
    [0, 1, 2],
    msg="UCD 17 line 711",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{308}\u{d}"),
    [0, 2, 3],
    msg="UCD 17 line 712",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{a}"),
    [0, 1, 2],
    msg="UCD 17 line 713",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{308}\u{a}"),
    [0, 2, 3],
    msg="UCD 17 line 714",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{0}"),
    [0, 1, 2],
    msg="UCD 17 line 715",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{308}\u{0}"),
    [0, 2, 3],
    msg="UCD 17 line 716",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{94d}"),
    [0, 2],
    msg="UCD 17 line 717",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{308}\u{94d}"),
    [0, 3],
    msg="UCD 17 line 718",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{300}"),
    [0, 2],
    msg="UCD 17 line 719",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{308}\u{300}"),
    [0, 3],
    msg="UCD 17 line 720",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{200c}"),
    [0, 2],
    msg="UCD 17 line 721",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{308}\u{200c}"),
    [0, 3],
    msg="UCD 17 line 722",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{200d}"),
    [0, 2],
    msg="UCD 17 line 723",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{308}\u{200d}"),
    [0, 3],
    msg="UCD 17 line 724",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{1f1e6}"),
    [0, 1, 3],
    msg="UCD 17 line 725",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{308}\u{1f1e6}"),
    [0, 2, 4],
    msg="UCD 17 line 726",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{6dd}"),
    [0, 1, 2],
    msg="UCD 17 line 727",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{308}\u{6dd}"),
    [0, 2, 3],
    msg="UCD 17 line 728",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{903}"),
    [0, 2],
    msg="UCD 17 line 729",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{308}\u{903}"),
    [0, 3],
    msg="UCD 17 line 730",
  )
}

///|
test "Unicode 17 grapheme vectors 705..736" {
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{1100}"),
    [0, 1, 2],
    msg="UCD 17 line 731",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{308}\u{1100}"),
    [0, 2, 3],
    msg="UCD 17 line 732",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{1160}"),
    [0, 1, 2],
    msg="UCD 17 line 733",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{308}\u{1160}"),
    [0, 2, 3],
    msg="UCD 17 line 734",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{11a8}"),
    [0, 1, 2],
    msg="UCD 17 line 735",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{308}\u{11a8}"),
    [0, 2, 3],
    msg="UCD 17 line 736",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{ac00}"),
    [0, 1, 2],
    msg="UCD 17 line 737",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{308}\u{ac00}"),
    [0, 2, 3],
    msg="UCD 17 line 738",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{ac01}"),
    [0, 1, 2],
    msg="UCD 17 line 739",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{308}\u{ac01}"),
    [0, 2, 3],
    msg="UCD 17 line 740",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{915}"),
    [0, 1, 2],
    msg="UCD 17 line 741",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{308}\u{915}"),
    [0, 2, 3],
    msg="UCD 17 line 742",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{a9}"),
    [0, 1, 2],
    msg="UCD 17 line 743",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{308}\u{a9}"),
    [0, 2, 3],
    msg="UCD 17 line 744",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{20}"),
    [0, 1, 2],
    msg="UCD 17 line 745",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{308}\u{20}"),
    [0, 2, 3],
    msg="UCD 17 line 746",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{378}"),
    [0, 1, 2],
    msg="UCD 17 line 747",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{378}\u{308}\u{378}"),
    [0, 2, 3],
    msg="UCD 17 line 748",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{d}\u{a}\u{61}\u{a}\u{308}"),
    [0, 2, 3, 4, 5],
    msg="UCD 17 line 749",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{61}\u{308}"),
    [0, 2],
    msg="UCD 17 line 750",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{20}\u{200d}\u{646}"),
    [0, 2, 3],
    msg="UCD 17 line 751",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{646}\u{200d}\u{20}"),
    [0, 2, 3],
    msg="UCD 17 line 752",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1100}\u{1100}"),
    [0, 2],
    msg="UCD 17 line 753",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac00}\u{11a8}\u{1100}"),
    [0, 2, 3],
    msg="UCD 17 line 754",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ac01}\u{11a8}\u{1100}"),
    [0, 2, 3],
    msg="UCD 17 line 755",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f1e6}\u{1f1e7}\u{1f1e8}\u{62}"),
    [0, 4, 6, 7],
    msg="UCD 17 line 756",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{61}\u{1f1e6}\u{1f1e7}\u{1f1e8}\u{62}"),
    [0, 1, 5, 7, 8],
    msg="UCD 17 line 757",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{61}\u{1f1e6}\u{1f1e7}\u{200d}\u{1f1e8}\u{62}"),
    [0, 1, 6, 8, 9],
    msg="UCD 17 line 758",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{61}\u{1f1e6}\u{200d}\u{1f1e7}\u{1f1e8}\u{62}"),
    [0, 1, 4, 8, 9],
    msg="UCD 17 line 759",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{61}\u{1f1e6}\u{1f1e7}\u{1f1e8}\u{1f1e9}\u{62}"),
    [0, 1, 5, 9, 10],
    msg="UCD 17 line 760",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{61}\u{200d}"),
    [0, 2],
    msg="UCD 17 line 761",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{61}\u{308}\u{62}"),
    [0, 2, 3],
    msg="UCD 17 line 762",
  )
}

///|
test "Unicode 17 grapheme vectors 737..766" {
  @debug.assert_eq(
    @cells.boundaries("\u{61}\u{903}\u{62}"),
    [0, 2, 3],
    msg="UCD 17 line 763",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{61}\u{600}\u{62}"),
    [0, 1, 3],
    msg="UCD 17 line 764",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f476}\u{1f3ff}\u{1f476}"),
    [0, 4, 6],
    msg="UCD 17 line 765",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{61}\u{1f3ff}\u{1f476}"),
    [0, 3, 5],
    msg="UCD 17 line 766",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{61}\u{1f3ff}\u{1f476}\u{200d}\u{1f6d1}"),
    [0, 3, 8],
    msg="UCD 17 line 767",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f476}\u{1f3ff}\u{308}\u{200d}\u{1f476}\u{1f3ff}"),
    [0, 10],
    msg="UCD 17 line 768",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1f6d1}\u{200d}\u{1f6d1}"),
    [0, 5],
    msg="UCD 17 line 769",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{61}\u{200d}\u{1f6d1}"),
    [0, 2, 4],
    msg="UCD 17 line 770",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{2701}\u{200d}\u{2701}"),
    [0, 2, 3],
    msg="UCD 17 line 771",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{61}\u{200d}\u{2701}"),
    [0, 2, 3],
    msg="UCD 17 line 772",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{924}"),
    [0, 1, 2],
    msg="UCD 17 line 773",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{94d}\u{924}"),
    [0, 3],
    msg="UCD 17 line 774",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{94d}\u{94d}\u{924}"),
    [0, 4],
    msg="UCD 17 line 775",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{94d}\u{200d}\u{924}"),
    [0, 4],
    msg="UCD 17 line 776",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{93c}\u{200d}\u{94d}\u{924}"),
    [0, 5],
    msg="UCD 17 line 777",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{93c}\u{94d}\u{200d}\u{924}"),
    [0, 5],
    msg="UCD 17 line 778",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{94d}\u{924}\u{94d}\u{92f}"),
    [0, 5],
    msg="UCD 17 line 779",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{94d}\u{61}"),
    [0, 2, 3],
    msg="UCD 17 line 780",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{61}\u{94d}\u{924}"),
    [0, 2, 3],
    msg="UCD 17 line 781",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{3f}\u{94d}\u{924}"),
    [0, 2, 3],
    msg="UCD 17 line 782",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{915}\u{94d}\u{94d}\u{924}"),
    [0, 4],
    msg="UCD 17 line 783",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{ab8}\u{afb}\u{acd}\u{ab8}\u{afb}"),
    [0, 5],
    msg="UCD 17 line 784",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1019}\u{1039}\u{1018}\u{102c}\u{1037}"),
    [0, 3, 5],
    msg="UCD 17 line 785",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1004}\u{103a}\u{1039}\u{1011}\u{1039}\u{1011}"),
    [0, 6],
    msg="UCD 17 line 786",
  )
  @debug.assert_eq(
    @cells.boundaries(
      "\u{1b12}\u{1b01}\u{1b32}\u{1b44}\u{1b2f}\u{1b32}\u{1b44}\u{1b22}\u{1b44}\u{1b2c}\u{1b32}\u{1b44}\u{1b22}\u{1b38}",
    ),
    [0, 2, 5, 10, 14],
    msg="UCD 17 line 787",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{179f}\u{17d2}\u{178f}\u{17d2}\u{179a}\u{17b8}"),
    [0, 6],
    msg="UCD 17 line 788",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1b26}\u{1b17}\u{1b44}\u{1b13}"),
    [0, 1, 4],
    msg="UCD 17 line 789",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1b27}\u{1b13}\u{1b44}\u{1b0b}\u{1b0b}\u{1b04}"),
    [0, 1, 4, 6],
    msg="UCD 17 line 790",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{1795}\u{17d2}\u{17af}\u{1798}"),
    [0, 3, 4],
    msg="UCD 17 line 791",
  )
  @debug.assert_eq(
    @cells.boundaries("\u{17a0}\u{17d2}\u{17ab}\u{1791}\u{17d0}\u{1799}"),
    [0, 3, 5, 6],
    msg="UCD 17 line 792",
  )
}
