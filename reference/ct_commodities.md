# Search product codes

Look for products in the UN's lists, which come with the package.

## Usage

``` r
ct_commodities(query = NULL, level = NULL, classification = "HS")
```

## Arguments

- query:

  A word or phrase to find in the descriptions, or the first digits of a
  code. `NULL` (the default) returns the whole list.

- level:

  Digits of the code: `2`, `4` or `6` for the Harmonised System. `NULL`
  (the default) returns all levels.

- classification:

  `"HS"` (Harmonised System) or `"SITC"`, each with all its editions
  together, `"BEC"` (Revision 4) or `"EBOPS"` (services).

## Value

A data frame with columns `code`, `description`, `level` (number of
characters in the code) and `parent`.

## Examples

``` r
ct_commodities("petroleum", level = 4)
#>    code
#> 1  2705
#> 2  2709
#> 3  2710
#> 4  2711
#> 5  2712
#> 6  2713
#> 7  2715
#> 8  3403
#> 9  3819
#> 10 3826
#> 11 3911
#> 12 6807
#>                                                                                                                                                                                                                                 description
#> 1                                                                                                                            Coal gas, water gas, producer gas and similar gases, other than petroleum gases and other gaseous hydrocarbons
#> 2                                                                                                                                                                          Petroleum oils and oils obtained from bituminous minerals; crude
#> 3  Petroleum oils and oils from bituminous minerals, not crude; preparations n.e.c, containing by weight 70% or more of petroleum oils or oils from bituminous minerals; these being the basic constituents of the preparations; waste oils
#> 4                                                                                                                                                                                            Petroleum gases and other gaseous hydrocarbons
#> 5                                Petroleum jelly; paraffin wax, micro-crystalline petroleum wax, slack wax, ozokerite, lignite wax, peat wax, other mineral waxes, similar products obtained by synthesis, other processes; coloured or not
#> 6                                                                                                                             Petroleum coke, petroleum bitumen; other residues of petroleum oils or oils obtained from bituminous minerals
#> 7                                                                       Bituminous mixtures based on natural asphalt; on natural bitumen, on petroleum bitumen, on mineral tar or on mineral tar pitch (e.g. bituminous mastics, cut-backs)
#> 8                                    Lubricating preparations and those used in oil or grease treatment of textile and similar materials; excluding preparations containing 70% or more (by weight) of petroleum or bituminous mineral oils
#> 9                                            Hydraulic brake fluids and other prepared liquids for hydraulic transmission, not containing or containing less than 70% by weight of petroleum oils or oils obtained from bituminous minerals
#> 10                                                                                         Biodiesel and mixtures thereof; not containing or containing less than 70% by weight of petroleum oils or oils obtained from bituminous minerals
#> 11                                                                  Petroleum resins, coumarone-indene resins, polyterpenes, polysulphides, polysulphones and similar products of chemical synthesis n.e.c. in chapter 39, in primary forms
#> 12                                                                                                                                                         Asphalt or similar material; articles (e.g. petroleum bitumen or coal tar pitch)
#>    level parent
#> 1      4     27
#> 2      4     27
#> 3      4     27
#> 4      4     27
#> 5      4     27
#> 6      4     27
#> 7      4     27
#> 8      4     34
#> 9      4     38
#> 10     4     38
#> 11     4     39
#> 12     4     68

# Everything under chapter 26, ores
ct_commodities("26", level = 4)
#>    code
#> 1  2505
#> 2  2601
#> 3  2602
#> 4  2603
#> 5  2604
#> 6  2605
#> 7  2606
#> 8  2607
#> 9  2608
#> 10 2609
#> 11 2610
#> 12 2611
#> 13 2612
#> 14 2613
#> 15 2614
#> 16 2615
#> 17 2616
#> 18 2617
#> 19 2618
#> 20 2619
#> 21 2620
#> 22 2621
#> 23 8428
#>                                                                                                                                                     description
#> 1                                                            Sands of all kinds; natural, whether or not coloured, other than metal-bearing sands of chapter 26
#> 2                                                                                                    Iron ores and concentrates; including roasted iron pyrites
#> 3  Manganese ores and concentrates, including ferruginous manganese ores and concentrates with a manganese content of 20% or more, calculated on the dry weight
#> 4                                                                                                                                  Copper ores and concentrates
#> 5                                                                                                                                  Nickel ores and concentrates
#> 6                                                                                                                                  Cobalt ores and concentrates
#> 7                                                                                                                               Aluminium ores and concentrates
#> 8                                                                                                                                    Lead ores and concentrates
#> 9                                                                                                                                    Zinc ores and concentrates
#> 10                                                                                                                                    Tin ores and concentrates
#> 11                                                                                                                               Chromium ores and concentrates
#> 12                                                                                                                               Tungsten ores and concentrates
#> 13                                                                                                                     Uranium or thorium ores and concentrates
#> 14                                                                                                                             Molybdenum ores and concentrates
#> 15                                                                                                                               Titanium ores and concentrates
#> 16                                                                                               Niobium, tantalum, vanadium or zirconium ores and concentrates
#> 17                                                                                                                         Precious metal ores and concentrates
#> 18                                                                                                            Ores and concentrates; n.e.c. in heading no. 2601
#> 19                                                                                            Granulated slag (slag sand) from the manufacture of iron or steel
#> 20                                                    Slag, dross; (other than granulated slag), scalings and other waste from the manufacture of iron or steel
#> 21                                            Slag, ash and residues; (not from the manufacture of iron or steel) containing metals, arsenic or their compounds
#> 22                                Slag and ash n.e.c. in chapter 26; including seaweed ash (kelp) and ash and residues from the incineration of municipal waste
#> 23                  Lifting, handling, loading or unloading machinery; n.e.c. in heading no. 8425, 8426 or 8427 (e.g. lifts, escalators, conveyors, teleferics)
#>    level parent
#> 1      4     25
#> 2      4     26
#> 3      4     26
#> 4      4     26
#> 5      4     26
#> 6      4     26
#> 7      4     26
#> 8      4     26
#> 9      4     26
#> 10     4     26
#> 11     4     26
#> 12     4     26
#> 13     4     26
#> 14     4     26
#> 15     4     26
#> 16     4     26
#> 17     4     26
#> 18     4     26
#> 19     4     26
#> 20     4     26
#> 21     4     26
#> 22     4     26
#> 23     4     84

ct_commodities("transport", classification = "EBOPS")
#>    code
#> 1   205
#> 2   206
#> 3   210
#> 4   214
#> 5   218
#> 6   219
#> 7   223
#> 8   227
#> 9   231
#> 10  232
#> 11  950
#> 12    3
#> 13  3.1
#> 14 3.11
#> 15  3.2
#> 16  3.3
#> 17  3.5
#> 18  3.6
#> 19  3.7
#> 20  3.8
#> 21  3.9
#> 22  4.0
#> 23 4a.2
#> 24   SC
#> 25  SC1
#> 26  SC2
#> 27  SC3
#> 28 SC3A
#> 29 SC3B
#> 30 SC3C
#> 31 SC3D
#> 32 SC3E
#> 33 SC3G
#> 34  SD2
#>                                                                      description
#> 1                                                              1. Transportation
#> 2                                                              1.1 Sea transport
#> 3                                                              1.2 Air transport
#> 4                                                            1.3 Other transport
#> 5                                  1.4 Other transport of which: Space transport
#> 6                                   1.5 Other transport of which: Rail transport
#> 7                                   1.6 Other transport of which: Road transport
#> 8                        1.7 Other transport of which: Inland waterway transport
#> 9  1.8 Other transport of which: Pipeline transport and electricity transmission
#> 10                          1.9 Other supporting an auxiliary transport services
#> 11       1. Freight transportation on merchandise, valued on a transaction basis
#> 12                                                                   3 Transport
#> 13                                                             3.1 Sea transport
#> 14                        3.11 Other supporting and auxiliary transport services
#> 15                                                             3.2 Air transport
#> 16                                                  3.3 Other modes of transport
#> 17                                                           3.5 Space transport
#> 18                                                            3.6 Rail transport
#> 19                                                            3.7 Road transport
#> 20                                                 3.8 Inland waterway transport
#> 21                                                        3.9 Pipeline transport
#> 22                4.0 Tourism-related services in travel and passenger transport
#> 23                                                 4a.2 Local transport services
#> 24                                                                     Transport
#> 25                                                                 Sea transport
#> 26                                                                 Air transport
#> 27                                                      Other modes of transport
#> 28                                                               Space transport
#> 29                                                                Rail transport
#> 30                                                                Road transport
#> 31                                                     Inland waterway transport
#> 32                                                            Pipeline transport
#> 33                             Other supporting and auxiliary transport services
#> 34                                                      Local transport services
#>    level parent
#> 1      3    200
#> 2      3    205
#> 3      3    205
#> 4      3    205
#> 5      3    205
#> 6      3    205
#> 7      3    205
#> 8      3    205
#> 9      3    205
#> 10     3    205
#> 11     3    999
#> 12     1   <NA>
#> 13     3      3
#> 14     4      3
#> 15     3      3
#> 16     3      3
#> 17     3      3
#> 18     3      3
#> 19     3      3
#> 20     3      3
#> 21     3      3
#> 22     3   <NA>
#> 23     4      4
#> 24     2      S
#> 25     3     SC
#> 26     3     SC
#> 27     3     SC
#> 28     4     SC
#> 29     4     SC
#> 30     4     SC
#> 31     4     SC
#> 32     4     SC
#> 33     4     SC
#> 34     3     SD
```
