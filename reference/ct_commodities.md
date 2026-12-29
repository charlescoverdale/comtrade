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

  Digits of the code: `2`, `4` or `6` for the Harmonised System, `1` to
  `5` for SITC and `1` to `3` for BEC. `NULL` (the default) returns all
  of them.

- classification:

  `"HS"` (Harmonised System) or `"SITC"` (Standard International Trade
  Classification), each with all its editions together, or `"BEC"`
  (Broad Economic Categories, Revision 4).

## Value

A data frame with columns `code`, `description`, `level` (digits in the
code) and `parent` (the code one level up). It has no rows if nothing
matches.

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
```
