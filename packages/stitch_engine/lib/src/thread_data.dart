// Made by tool/generate_threads.dart from data/threads. Do not edit.

const dmcCsv = r'''
code,name,color
White,White,FCFBF8
B5200,Snow White,FFFFFF
Ecru,Ecru,F0EADA
01,White Tin,E3E3E6
02,Tin,D7D7D8
03,Tin Medium,B8B8BB
04,Tin Dark,AEAEB1
05,Driftwood Light,E3CCBE
06,Driftwood Medium Light,DCC6B8
07,Driftwood,8F7B6E
08,Driftwood Dark,6A5046
09,Cocoa Very Dark,55200E
10,Tender Green Very Light,EDFED9
11,Tender Green Light,E2EDB5
12,Tender Green,CDD99A
13,Nile Green Medium Light,BFF6E0
14,Apple Green Pale,D0FBB2
15,Apple Green,D1EDA4
16,Chartreuse Light,C9C258
17,Yellow Plum Light,E5E272
18,Yellow Plum,D9D56D
19,Autumn Gold Medium Light,F7C95F
20,Shrimp,F7AF93
21,Alizarin Light,D79982
22,Alizarin,BC604E
23,Apple Blossom,EDE2ED
24,White Lavender,E0D7EE
25,Lavender Ultra Light,DAD2E9
26,Lavender Pale,D7CAE6
27,White Violet,F0EEF9
28,Eggplant Medium Light,9086A9
29,Eggplant,674076
30,Blueberry Medium Light,7D77A5
31,Blueberry,50518D
32,Blueberry Dark,4D2E8A
33,Fuchsia,9C599E
34,Fuchsia Dark,7D3064
35,Fuchsia Very Dark,46052D
150,Dusty Rose Ult Vy Dk,AB0249
151,Dusty Rose Vry Lt,F0CED4
152,Shell Pink Med Light,E2A099
153,Violet Very Light,E6CCD9
154,Grape Very Dark,572433
155,Blue Violet Med Dark,9891B6
156,Blue Violet Med Lt,A3AED1
157,Cornflower Blue Vy Lt,BBC3D9
158,Cornflower Blu M V D,4C526E
159,Blue Gray Light,C7CAD7
160,Blue Gray Medium,999FB7
161,Blue Gray,7880A4
162,Blue Ultra Very Light,DBECF5
163,Celadon Green Md,4D8361
164,Forest Green Lt,C8D8B8
165,Moss Green Vy Lt,EFF4A4
166,Moss Green Md Lt,C0C840
167,Yellow Beige V Dk,A77C49
168,Pewter Very Light,D1D1D1
169,Pewter Light,848484
208,Lavender Very Dark,835B8B
209,Lavender Dark,A37BA7
210,Lavender Medium,C39FC3
211,Lavender Light,E3CBE3
221,Shell Pink Vy Dk,883E43
223,Shell Pink Light,CC847C
224,Shell Pink Very Light,EBB7AF
225,Shell Pink Ult Vy Lt,FFDFD5
300,Mahogany Vy Dk,6F2F00
301,Mahogany Med,B35F2B
304,Red Medium,B71F33
307,Lemon,FDED54
309,Rose Dark,BA4A4A
310,Black,000000
311,Wedgewood Ult VyDk,1C5066
312,Baby Blue Very Dark,35668B
315,Antique Mauve Md Dk,814952
316,Antique Mauve Med,B7737F
317,Pewter Gray,6C6C6C
318,Steel Gray Lt,ABABAB
319,Pistachio Grn Vy Dk,205F2E
320,Pistachio Green Med,69885A
321,Red,C72B3B
322,Baby Blue Dark,5A8FB8
326,Rose Very Dark,B33B4B
327,Violet Dark,633666
333,Blue Violet Very Dark,5C5478
334,Baby Blue Medium,739FC1
335,Rose,EE546E
336,Navy Blue,253B73
340,Blue Violet Medium,ADA7C7
341,Blue Violet Light,B7BFDD
347,Salmon Very Dark,BF2D2D
349,Coral Dark,D21035
350,Coral Medium,E04848
351,Coral,E96A67
352,Coral Light,FD9C97
353,Peach,FED7CC
355,Terra Cotta Dark,984436
356,Terra Cotta Med,C56A5B
367,Pistachio Green Dk,617A52
368,Pistachio Green Lt,A6C298
369,Pistachio Green Vy Lt,D7EDCC
370,Mustard Medium,B89D64
371,Mustard,BFA671
372,Mustard Lt,CCB784
400,Mahogany Dark,8F430F
402,Mahogany Vy Lt,F7A777
407,Desert Sand Med,BB8161
413,Pewter Gray Dark,565656
414,Steel Gray Dk,8C8C8C
415,Pearl Gray,D3D3D6
420,Hazelnut Brown Dk,A07042
422,Hazelnut Brown Lt,C69F7B
433,Brown Med,7A451F
434,Brown Light,985E33
435,Brown Very Light,B87748
436,Tan,CB9051
437,Tan Light,E4BB8E
444,Lemon Dark,FFD600
445,Lemon Light,FFFB8B
451,Shell Gray Dark,917B73
452,Shell Gray Med,C0B3AE
453,Shell Gray Light,D7CECB
469,Avocado Green,72843C
470,Avocado Grn Lt,94AB4F
471,Avocado Grn V Lt,AEBF79
472,Avocado Grn U Lt,D8E498
498,Red Dark,A7132B
500,Blue Green Vy Dk,044D33
501,Blue Green Dark,396F52
502,Blue Green,5B9071
503,Blue Green Med,7BAC94
504,Blue Green Vy Lt,C4DECC
505,Jade Green,338362
517,Wedgewood Dark,3B768F
518,Wedgewood Light,4F93A7
519,Sky Blue,7EB1C8
520,Fern Green Dark,666D4F
522,Fern Green,969E7E
523,Fern Green Lt,ABB197
524,Fern Green Vy Lt,C4CDAC
535,Ash Gray Vy Lt,636458
543,Beige Brown Ult Vy Lt,F2E3CE
550,Violet Very Dark,5C184E
552,Violet  Medium,803A6B
553,Violet,A3638B
554,Violet Light,DBB3CB
561,Celadon Green VD,2C6A45
562,Jade Medium,53976A
563,Jade Light,8FC098
564,Jade Very Light,A7CDAF
580,Moss Green Dk,888D33
581,Moss Green,A7AE38
597,Turquoise,5BA3B3
598,Turquoise Light,90C3CC
600,Cranberry Very Dark,CD2F63
601,Cranberry Dark,D1286A
602,Cranberry Medium,E24874
603,Cranberry,FFA4BE
604,Cranberry Light,FFB0BE
605,Cranberry Very Light,FFC0CD
606,Orange-Red Bright,FA3203
608,Burnt Orange Bright,FD5D35
610,Drab Brown Dk,796047
611,Drab Brown,967656
612,Drab Brown Lt,BC9A78
613,Drab Brown V Lt,DCC4AA
632,Desert Sand Ult Vy Dk,875539
640,Beige Gray Vy Dk,857B61
642,Beige Gray Dark,A49878
644,Beige Gray Med,DDD8CB
645,Beaver Gray Vy Dk,6E655C
646,Beaver Gray Dk,877D73
647,Beaver Gray Med,B0A69C
648,Beaver Gray Lt,BCB4AC
666,Bright Red,E31D42
676,Old Gold Lt,E5CE97
677,Old Gold Vy Lt,F5ECCB
680,Old Gold Dark,BC8D0E
699,Green,056517
700,Green Bright,07731B
701,Green Light,3F8F29
702,Kelly Green,47A72F
703,Chartreuse,7BB547
704,Chartreuse Bright,9ECF34
712,Cream,FFFBEF
718,Plum,9C2462
720,Orange Spice Dark,E55C1F
721,Orange Spice Med,F27842
722,Orange Spice Light,F7976F
725,Topaz Med Lt,FFC840
726,Topaz Light,FDD755
727,Topaz Vy Lt,FFF1AF
728,Topaz,E4B468
729,Old Gold Medium,D0A53E
730,Olive Green V Dk,827B30
731,Olive Green Dk,938B37
732,Olive Green,948C36
733,Olive Green Md,BCB34C
734,Olive Green Lt,C7C077
738,Tan Very Light,ECCC9E
739,Tan Ult Vy Lt,F8E4C8
740,Tangerine,FF8B00
741,Tangerine Med,FFA32B
742,Tangerine Light,FFBF57
743,Yellow Med,FED376
744,Yellow Pale,FFE793
745,Yellow Pale Light,FFE9AD
746,Off White,FCFCEE
747,Peacock Blue Vy Lt,E5FCFD
754,Peach Light,F7CBBF
758,Terra Cotta Vy Lt,EEAA9B
760,Salmon,F5ADAD
761,Salmon Light,FFC9C9
762,Pearl Gray Vy Lt,ECECEC
772,Yellow Green Vy Lt,E4ECD4
775,Baby Blue Very Light,D9EBF1
776,Pink Medium,FCB0B9
777,Raspberry Very Dark,913546
778,Antique Mauve Vy Lt,DFB3BB
779,Cocoa Dark,624B45
780,Topaz Ultra Vy Dk,94631A
781,Topaz Very Dark,A26D20
782,Topaz Dark,AE7720
783,Topaz Medium,CE9124
791,Cornflower Blue V D,464563
792,Cornflower Blue Dark,555B7B
793,Cornflower Blue Med,707DA2
794,Cornflower Blue Light,8F9CC1
796,Royal Blue Dark,11416D
797,Royal Blue,13477D
798,Delft Blue Dark,466A8E
799,Delft Blue Medium,748EB6
800,Delft Blue Pale,C0CCDE
801,Coffee Brown Dk,653919
803,Baby Blue Ult Vy Dk,2C597C
806,Peacock Blue Dark,3D95A5
807,Peacock Blue,64ABBA
809,Delft Blue,94A8C6
813,Blue Light,A1C2D7
814,Garnet Dark,7B001B
815,Garnet Medium,87071F
816,Garnet,970B23
817,Coral Red Very Dark,BB051F
818,Baby Pink,FFDFD9
819,Baby Pink Light,FFEEEB
820,Royal Blue Very Dark,0E365C
822,Beige Gray Light,E7E2D3
823,Navy Blue Dark,213063
824,Blue Very Dark,396987
825,Blue Dark,4781A5
826,Blue Medium,6B9EBF
827,Blue Very Light,BDDDED
828,Sky Blue Vy Lt,C5E8ED
829,Golden Olive Vy Dk,7E6B42
830,Golden Olive Dk,8D784B
831,Golden Olive Md,AA8F56
832,Golden Olive,BD9B51
833,Golden Olive Lt,C8AB6C
834,Golden Olive Vy Lt,DBBE7F
838,Beige Brown Vy Dk,594937
839,Beige Brown Dk,675541
840,Beige Brown Med,9A7C5C
841,Beige Brown Lt,B69B7E
842,Beige Brown Vy Lt,D1BAA1
844,Beaver Gray Ult Dk,484848
869,Hazelnut Brown V Dk,835E39
890,Pistachio Grn Ult V D,174923
891,Carnation Dark,FF5773
892,Carnation Medium,FF798C
893,Carnation Light,FC90A2
894,Carnation Very Light,FFB2BB
895,Hunter Green Vy Dk,1B5300
898,Coffee Brown Vy Dk,492A13
899,Rose Medium,F27688
900,Burnt Orange Dark,D15807
902,Garnet Very Dark,822637
904,Parrot Green V Dk,557822
905,Parrot Green Dk,628A28
906,Parrot Green Md,7FB335
907,Parrot Green Lt,C7E666
909,Emerald Green Vy Dk,156F49
910,Emerald Green Dark,187E56
911,Emerald Green Med,189065
912,Emerald Green Lt,1B9D6B
913,Nile Green Med,6DAB77
915,Plum Dark,820043
917,Plum Medium,9B1359
918,Red‑Copper Dark,82340A
919,Red‑Copper,A64510
920,Copper Med,AC5414
921,Copper,C66218
922,Copper Light,E27323
924,Gray Green Vy Dark,566A6A
926,Gray Green Med,98AEAE
927,Gray Green Light,BDCBCB
928,Gray Green Vy Lt,DDE3E3
930,Antique Blue Dark,455C71
931,Antique Blue Medium,6A859E
932,Antique Blue Light,A2B5C6
934,Avocado Grn Black,313919
935,Avocado Green Dk,424D21
936,Avocado Grn V Dk,4C5826
937,Avocado Green Md,627133
938,Coffee Brown Ult Dk,361F0E
939,Navy Blue Very Dark,1B2853
943,Green Bright Md,3D9384
945,Tawny,FBD5BB
946,Burnt Orange Med,EB6307
947,Burnt Orange,FF7B4D
948,Peach Very Light,FEE7DA
950,Desert Sand Light,EED3C4
951,Tawny Light,FFE2CF
954,Nile Green,88BA91
955,Nile Green Light,A2D6AD
956,Geranium,FF9191
957,Geranium Pale,FDB5B5
958,Sea Green Dark,3EB6A1
959,Sea Green Med,59C7B4
961,Dusty Rose Dark,CF7373
962,Dusty Rose Medium,E68A8A
963,Dusty Rose Ult Vy Lt,FFD7D7
964,Sea Green Light,A9E2D8
966,Jade Ultra Vy Lt,B9D7C0
967,Apricot Very Light,FFDED5
970,Pumpkin Light,F78B13
971,Pumpkin,F67F00
972,Canary Deep,FFB515
973,Canary Bright,FFE300
975,Golden Brown Dk,914F12
976,Golden Brown Med,C28142
977,Golden Brown Light,DC9C56
986,Forest Green Vy Dk,405230
987,Forest Green Dk,587141
988,Forest Green Med,738B5B
989,Forest Green,8DA675
991,Aquamarine Dk,477B6E
992,Aquamarine Lt,6FAE9F
993,Aquamarine Vy Lt,90C0B4
995,Electric Blue Dark,2696B6
996,Electric Blue Medium,30C2EC
3011,Khaki Green Dk,898A58
3012,Khaki Green Md,A6A75D
3013,Khaki Green Lt,B9B982
3021,Brown Gray Vy Dk,4F4B41
3022,Brown Gray Med,8E9078
3023,Brown Gray Light,B1AA97
3024,Brown Gray Vy Lt,EBEAE7
3031,Mocha Brown Vy Dk,4B3C2A
3032,Mocha Brown Med,B39F8B
3033,Mocha Brown Vy Lt,E3D8CC
3041,Antique Violet Medium,956F7C
3042,Antique Violet Light,B79DA7
3045,Yellow Beige Dk,BC966A
3046,Yellow Beige Md,D8BC9A
3047,Yellow Beige Lt,E7D6C1
3051,Green Gray Dk,5F6648
3052,Green Gray Md,889268
3053,Green Gray,9CA482
3064,Desert Sand,C48E70
3072,Beaver Gray Vy Lt,E6E8E8
3078,Golden Yellow Vy Lt,FDF9CD
3325,Baby Blue Light,B8D2E6
3326,Rose Light,FBADB4
3328,Salmon Dark,E36D6D
3340,Apricot Med,FF836F
3341,Apricot,FCAB98
3345,Hunter Green Dk,1B5915
3346,Hunter Green,406A3A
3347,Yellow Green Med,71935C
3348,Yellow Green Lt,CCD9B1
3350,Dusty Rose Ultra Dark,BC4365
3354,Dusty Rose Light,E4A6AC
3362,Pine Green Dk,5E6B47
3363,Pine Green Md,728256
3364,Pine Green,83975F
3371,Black Brown,1E1108
3607,Plum Light,C54989
3608,Plum Very Light,EA9CC4
3609,Plum Ultra Light,F4AED5
3685,Mauve Very Dark,881531
3687,Mauve,C96B70
3688,Mauve Medium,E7A9AC
3689,Mauve Light,FBBFC2
3705,Melon Dark,FF7992
3706,Melon Medium,FFADBC
3708,Melon Light,FFCBD5
3712,Salmon Medium,F18787
3713,Salmon Very Light,FFE2E2
3716,Dusty Rose Med Vy Lt,FFBDBD
3721,Shell Pink Dark,A14B51
3722,Shell Pink Med,BC6C64
3726,Antique Mauve Dark,9B5B66
3727,Antique Mauve Light,DBA9B2
3731,Dusty Rose Very Dark,DA6783
3733,Dusty Rose,E8879B
3740,Antique Violet Dark,785762
3743,Antique Violet Vy Lt,D7CBD3
3746,Blue Violet Dark,776B98
3747,Blue Violet Vy Lt,D3D7ED
3750,Antique Blue Very Dk,384C5E
3752,Antique Blue Very Lt,C7D1DB
3753,Antique Blue Ult Vy Lt,DBE2E9
3755,Baby Blue,93B4CE
3756,Baby Blue Ult Vy Lt,EEFCFC
3760,Wedgewood Med,3E85A2
3761,Sky Blue Light,ACD8E2
3765,Peacock Blue Vy Dk,347F8C
3766,Peacock Blue Light,99CFD9
3768,Gray Green Dark,657F7F
3770,Tawny Vy Light,FFEEE3
3771,Terra Cotta Ult Vy Lt,F4BBA9
3772,Desert Sand Vy Dk,A06C50
3773,Desert Sand Dark,B67552
3774,Desert Sand Vy Lt,F3E1D7
3776,Mahogany Light,CF7939
3777,Terra Cotta Vy Dk,863022
3778,Terra Cotta Light,D98978
3779,Rosewood Ult Vy Lt,F8CAC8
3781,Mocha Brown Dk,6B5743
3782,Mocha Brown Lt,D2BCA6
3787,Brown Gray Dark,625D50
3790,Beige Gray Ult Dk,7F6A55
3799,Pewter Gray Vy Dk,424242
3801,Melon Very Dark,E74967
3802,Antique Mauve Vy Dk,714149
3803,Mauve Dark,AB3357
3804,Cyclamen Pink Dark,E02876
3805,Cyclamen Pink,F3478B
3806,Cyclamen Pink Light,FF8CAE
3807,Cornflower Blue,60678C
3808,Turquoise Ult Vy Dk,366970
3809,Turquoise Vy Dark,3F7C85
3810,Turquoise Dark,488E9A
3811,Turquoise Very Light,BCE3E6
3812,Sea Green Vy Dk,2F8C84
3813,Blue Green Lt,B2D4BD
3814,Aquamarine,508B7D
3815,Celadon Green Dk,477759
3816,Celadon Green,65A57D
3817,Celadon Green Lt,99C3AA
3818,Emerald Grn Ult V Dk,115A3B
3819,Moss Green Lt,E0E868
3820,Straw Dark,DFB65F
3821,Straw,F3CE75
3822,Straw Light,F6DC98
3823,Yellow Ultra Pale,FFFDE3
3824,Apricot Light,FECDC2
3825,Pumpkin Pale,FDBD96
3826,Golden Brown,AD7239
3827,Golden Brown Pale,F7BB77
3828,Hazelnut Brown,B78B61
3829,Old Gold Vy Dark,A98204
3830,Terra Cotta,B95544
3831,Raspberry Dark,B32F48
3832,Raspberry Medium,DB556E
3833,Raspberry Light,EA8699
3834,Grape Dark,72375D
3835,Grape Medium,946083
3836,Grape Light,BA91AA
3837,Lavender Ultra Dark,6C3A6E
3838,Lavender Blue Dark,5C7294
3839,Lavender Blue Med,7B8EAB
3840,Lavender Blue Light,B0C0DA
3841,Baby Blue Pale,CDDFED
3842,Wedgewood Vry Dk,32667C
3843,Electric Blue,14AAD0
3844,Turquoise Bright Dark,12AEBA
3845,Turquoise Bright Med,04C4CA
3846,Turquoise Bright Light,06E3E6
3847,Teal Green Dark,347D75
3848,Teal Green Med,559392
3849,Teal Green Light,52B3A4
3850,Green Bright Dk,378477
3851,Green Bright Lt,49B3A1
3852,Straw Very Dark,CD9D37
3853,Autumn Gold Dk,F29746
3854,Autumn Gold Med,F2AF68
3855,Autumn Gold Lt,FAD396
3856,Mahogany Ult Vy Lt,FFD3B5
3857,Rosewood Dark,68251A
3858,Rosewood Med,964A3F
3859,Rosewood Light,BA8B7C
3860,Cocoa,7D5D57
3861,Cocoa Light,A68881
3862,Mocha Beige Dark,8A6E4E
3863,Mocha Beige Med,A4835C
3864,Mocha Beige Light,CBB69C
3865,Winter White,F9F7F1
3866,Mocha Brn Ult Vy Lt,FAF6F0
''';

const anchorCsv = r'''
code,name,color
1,Snow White,FDFBFF
2,White,FAFAFA
6,Salmon Very Light,F3D9CA
8,Salmon Light,F8B9AA
9,Salmon Medium Light,F39485
10,Salmon Medium,EB7A6B
11,Salmon Medium Dark,E47053
13,Salmon Dark,BC4128
19,Burgundy Medium,B6392F
20,Burgundy Medium Dark,873B20
22,Burgundy Very Dark,59091F
23,Carnation Ultra Light,F5CACF
24,Carnation Very Light,F6C3C7
25,Carnation Light,F5AFB8
26,Carnation Medium Light,FB8EA9
27,Carnation Medium,F86C8E
28,Carnation Medium Dark,F14F6A
29,Carnation Dark,D63941
31,Blush Light,F88A9D
33,Blush Medium,F66C77
35,Blush Dark,ED4B4B
36,Blossom Pink Light,F2AFB2
38,Blossom Pink Medium,EA647C
39,Blossom Pink Dark,C55153
40,Carmine Rose Light,F87399
41,Carmine Rose Medium Light,EE5B79
42,Carmine Rose Medium,BB484F
43,Carmine Rose Medium Dark,7D1428
44,Carmine Rose Dark,733518
45,Carmine Rose Very Dark,5F0F14
46,Crimson Red,CE2616
47,Carmine Red,A2331E
48,China Rose Very Light,F1DDE2
49,China Rose Light,F2CED2
50,China Rose Medium,F9A6C8
52,China Rose Medium Dark,FA80AA
54,China Rose Dark,F15A83
55,Beauty Rose Light,F78BB9
57,Beauty Rose Medium,E95C88
59,China Rose,A5443D
60,Magenta Light,E8A2BC
62,Magenta Medium,DB6292
63,Magenta Dark,CE4F78
65,Antique Rose Very Dark,97414B
66,Raspberry Light,E292B1
68,Raspberry Medium Light,BF5B78
69,Raspberry Medium,984554
70,Raspberry Dark,6C3831
72,Raspberry Very Dark,593427
73,Antique Rose Very Light,F1C9D2
74,Antique Rose Light,F1ABBC
75,Antique Rose Medium Light,EE8CAD
76,Antique Rose Medium,CE6F84
77,Antique Rose Medium Dark,B3536D
78,Antique Rose Dark,A5495F
85,Orchid Light,E9AED9
86,Orchid Medium Light,DC86BA
87,Orchid Medium,BC5492
88,Orchid Medium Dark,AF4479
89,Orchid Dark,AA3D6D
90,Plum Light,D5A8C5
92,Plum Medium,A95D9D
94,Plum Dark,8F427A
95,Violet Very Light,E0B3DA
96,Violet Light,DB98CD
97,Violet Medium Light,C17AB6
98,Violet Medium,AE6DAF
99,Violet,93518E
100,Violet Medium Dark,784374
101,Violet Dark,613964
102,Violet Very Dark,483056
103,Plum Very Light,E7C9E3
108,Lavender Light,BCA8D9
109,Lavender Medium Light,9F87C3
110,Lavender Medium,836CB6
111,Lavender Medium Dark,795799
112,Lavender Dark,5D3E7F
117,Thistle Light,91A5CD
118,Thistle Medium,7680BC
119,Thistle Dark,575495
120,Blueberry Light,A8C1DC
121,Blueberry Medium Light,7B96BB
122,Blueberry Medium,4B5E81
123,Blueberry Dark,384469
127,Indigo,0E1437
128,Cobalt Blue Light,BAD3E4
129,Cobalt Blue,94B6D5
130,Cobalt Blue Medium Light,82AACF
131,Cobalt Blue Medium,5475B4
132,Cobalt Blue Medium Dark,235292
133,Cobalt Blue Dark,1F4383
134,Cobalt Blue Very Dark,173267
136,Wedgewood Light,6388B2
137,Wedgewood Medium,4268A4
139,Wedgewood Dark,1F437A
140,Copen Blue Light,78A1C9
142,Copen Blue Medium,3062A6
143,Copen Blue Dark,204E8C
144,Delft Blue Very Light,8DAFCB
145,Delft Blue Light,6A91BA
146,Delft Blue,4977B3
147,Delft Blue Medium Light,255691
148,Delft Blue Medium,22466E
149,Delft Blue Medium Dark,173452
150,Delft Blue Dark,152247
152,Delft Blue Very Dark,0F1232
158,Sapphire Very Light,C5E3E1
159,Sapphire Light,A3C3DC
160,Sapphire Medium Light,8FBED8
161,Sapphire Medium,5B97B8
162,Sapphire Medium Dark,266A94
164,Sapphire Dark,114968
167,Surf Blue Very Light,8CC6CB
168,Surf Blue Light,5AA0AE
169,Surf Blue Medium,26728D
170,Surf Blue Dark,10516C
175,Ocean Blue Light,7B9AC0
176,Ocean Blue,6B7FAC
177,Ocean Blue Medium,4B5B92
178,Ocean Blue Dark,323F6A
185,Sea Green Light,88D8CC
186,Sea Green Medium Light,5BC5B4
187,Sea Green Medium,2EAC98
188,Sea Green Medium Dark,028874
189,Sea Green Dark,017766
203,Mint Green Light,87C999
204,Mint Green Medium,7AC294
205,Mint Green Dark,4CA872
206,Spruce Light,9FD4AF
208,Spruce Medium Light,72B286
209,Spruce,63AC74
210,Spruce Medium,438C57
211,Spruce Medium Dark,307048
212,Spruce Dark,246242
213,Juniper Very Light,BFD6B8
214,Juniper Light,9CBE98
215,Juniper Medium Light,73A87A
216,Juniper Medium,5B976F
217,Juniper Medium Dark,387852
218,Juniper Dark,27623F
225,Emerald Light,69B666
226,Emerald Medium Light,59AA57
227,Emerald Medium,369047
228,Emerald Medium Dark,227A3A
229,Emerald Dark,136933
230,Mint Green Very Dark,0D6F3F
231,Rose Gray Light,CAC5BB
232,Rose Gray Medium,B3B0A8
233,Rose Gray,938E8A
234,Charcoal Gray Light,C2CAC3
235,Charcoal Gray Medium,83918F
236,Charcoal Gray Dark,474D4B
238,Spring Green Medium,6CAF49
239,Spring Green Dark,569C36
240,Grass Green Light,A0C689
241,Grass Green,89C47F
242,Grass Green Medium Light,74B26C
243,Grass Green Medium,61A45F
244,Grass Green Medium Dark,468648
245,Grass Green Dark,2A7331
246,Grass Green Very Dark,205F2A
253,Parrot Green Very Light,CAE284
254,Parrot Green Light,C0D45F
255,Parrot Green Medium Light,93B535
256,Parrot Green Medium,759E2A
257,Parrot Green Medium Dark,5D9039
258,Parrot Green Dark,4E812C
259,Loden Green Very Light,D3E5A8
260,Loden Green Light,B9CC8D
261,Loden Green Medium Light,8EB176
262,Loden Green Medium,567844
263,Loden Green Dark,3A5228
264,Avocado Very Light,B5C788
265,Avocado Light,A3BF6F
266,Avocado Medium Light,86A04E
267,Avocado Medium,78913F
268,Avocado Medium Dark,536E31
269,Avocado Dark,3D5326
271,Soft Carnation,EEE0DA
273,Stone Gray Dark,5F5C46
274,Blue Mist Light,BFD4CE
275,Citrus Ultra Light,EEEFD3
276,Pearl,EADFBF
277,Desert Very Dark,795F19
278,Olive Green Light,DBD55E
279,Olive Green Medium Light,C2BD37
280,Olive Green Medium,A8A83B
281,Olive Green Dark,858227
288,Canary Yellow Light,F5ED65
289,Canary Yellow Medium Light,F7EC44
290,Canary Yellow Medium,FCE002
291,Canary Yellow Dark,FBD900
292,Jonquil Very Light,F1EE9B
293,Jonquil Light,F4ED76
295,Jonquil Medium Light,F6EB64
297,Jonquil Medium,FBD805
298,Jonquil Dark,FCCC00
300,Citrus Light,F0EEAC
301,Citrus,F4E787
302,Citrus Medium Light,F9D650
303,Citrus Medium,FBB220
304,Citrus Dark,F89808
305,Topaz Light,F5DA53
306,Topaz Medium Light,E3B527
307,Topaz Medium,D59E0C
308,Topaz Medium Dark,BC8519
309,Topaz Dark,A7741B
310,Topaz Very Dark,865918
311,Tangerine Very Light,F5D479
313,Tangerine Light,F9C361
314,Tangerine Medium Light,FA9715
316,Tangerine Dark,F27404
323,Apricot Light,FA905D
324,Apricot Medium,F37834
326,Apricot Dark,D2541E
328,Melon Light,FC9772
329,Melon Medium,F9733F
330,Melon Dark,F9632F
332,Blaze Light,F54818
333,Blaze Medium Light,F13E21
334,Blaze Medium,E42C13
335,Blaze Dark,EC2612
336,Terra Cotta Light,F0AC81
337,Terra Cotta Medium Light,E5936A
338,Terra Cotta,D57253
339,Terra Cotta Medium,BA5933
340,Terra Cotta Medium Dark,A64D27
341,Terra Cotta Dark,974521
342,Lilac Light,D4BDDE
343,Slate Blue,9DB9C7
347,Bark Light,DBAC75
349,Bark Medium,B37131
351,Bark Medium Dark,874C1C
352,Bark Dark,794A21
355,Mocha Medium,9B622C
357,Mocha Dark,784E1D
358,Coffee,765728
359,Coffee Medium,63491E
360,Coffee Dark,564520
361,Nutmeg Light,EDD193
362,Nutmeg Medium Light,E7BD70
363,Nutmeg Medium,DDA84D
365,Nutmeg Dark,B58029
366,Spice Very Light,E7CFA1
367,Spice Light,E3C58E
368,Spice Medium Light,D5AA70
369,Spice Medium,C99258
370,Spice Medium Dark,996126
371,Spice Dark,895B28
372,Desert Light,D3BE85
373,Desert Medium,BAA162
374,Desert Medium Dark,A58447
375,Desert Dark,96773B
376,Fawn Light,D3BD9E
378,Fawn Medium,AD9372
379,Fawn Dark,9E805D
380,Fudge,4F4321
381,Fudge Medium,423B1C
382,Fudge Dark,361C11
386,Citrus Very Light,EFEFC5
387,Ecru,E7E1C1
388,Ecru Medium,CBBF9E
390,Linen Light,D7D2B5
391,Linen,CAC1A0
392,Linen Medium,A49978
393,Linen Dark,7F765A
397,Gray Light,CCCDC7
398,Gray,B9BCB5
399,Gray Medium Light,9CA49D
400,Gray Medium,646967
401,Gray Dark,4F4F4D
403,Black,010101
410,Electric Blue Dark,0078A9
433,Ice Blue,37A9E7
681,Forest Dark,6D6E43
683,Turf Green,2A4F3B
778,Flesh Light,EEDDBE
779,Blue Mist Medium Dark,538483
830,Sierra Very Light,C9C2A0
831,Sierra Light,BFB38D
832,Sierra Medium,938B61
842,Fern Green Light,C4CC90
843,Fern Green,909855
844,Fern Green Medium,7E8241
845,Fern Green Medium Dark,69672F
846,Fern Green Dark,474D22
847,Blue Mist Very Light,CADBD1
848,Blue Mist,AABFB7
849,Blue Mist Medium Light,95AFA7
850,Blue Mist Medium,7CA09C
851,Blue Mist Dark,336365
852,Turf Very Light,D8CFA2
853,Turf Light,B7AB79
854,Turf Medium Light,A79A63
855,Turf Medium,9D8D52
856,Turf Dark,827840
858,Laurel Green Light,9FB28B
859,Laurel Green,889E75
860,Laurel Green Medium Light,73885D
861,Laurel Green Medium,506B3F
862,Laurel Green Dark,3A5232
868,Flesh Medium,EEB494
869,Amethyst Light,C6BCBF
870,Amethyst,AAA2B0
871,Amethyst Medium Light,877983
872,Amethyst Medium,756975
873,Amethyst Dark,5E494F
874,Saffron Medium,D4B660
875,Pine Light,97C5A7
876,Pine,649E7C
877,Pine Medium,4F8E6D
878,Pine Medium Dark,376C4C
879,Pine Dark,235C41
880,Copper Light,EAD4B4
881,Copper,E9CFA8
882,Copper Medium Light,E1AA81
883,Copper Medium,CB8D62
884,Copper Dark,B76B3D
885,Sand Stone Light,E5DFB4
886,Sand Stone,CDC386
887,Sand Stone Medium Light,D1BF7B
888,Sand Stone Medium,A58E45
889,Sand Stone Medium Dark,7D6232
890,Brass Light,CBA346
891,Brass,E7C465
892,Rose Wine Light,E8D4C3
893,Rose Wine,E7BCAE
894,Rose Wine Medium Light,DBA297
895,Rose Wine Medium,D0827D
896,Rose Wine Dark,914F4B
897,Rose Wine Very Dark,733F33
898,Sierra,8E7E4F
899,Tawny Light,B4AA8F
900,Pewter Light,B0BAA8
901,Brass Medium,BA9337
903,Tawny Medium,887A56
904,Tawny,6B6243
905,Tawny Dark,4C4229
906,Brass Dark,5D4919
907,Saffron Dark,B49520
914,Flesh Medium Dark,C4956E
920,Denim Light,81A4AE
921,Denim Medium,608488
922,Denim Dark,506F73
923,Emerald Very Dark,175A34
924,Olive Green Very Dark,64681E
925,Tangerine Very Dark,F05E03
926,Ecru Very Light,EAEAD8
928,Larkspur Light,9ED0DB
933,Fawn Very Light,E5D2B2
936,Fawn Very Dark,7D5A36
939,Stormy Blue Medium,7B90AD
940,Stormy Blue Medium Dark,3F6594
941,Stormy Blue Very Dark,3B4F7B
942,Wheat Light,E1CB8A
943,Wheat Medium,C5A561
944,Wheat Dark,8D672A
945,Harvest Medium,BAAF61
956,Harvest Light,D2CB94
968,Wineberry Light,E7C1BA
969,Wineberry Medium,C59194
970,Wineberry Medium Dark,A66571
972,Wineberry Dark,874253
975,Sea Blue Light,B3CFD3
976,Sea Blue Medium Light,9CBFCC
977,Sea Blue Medium,6D92AF
978,Sea Blue Medium Dark,4E7B97
979,Sea Blue Dark,2D5B7F
1001,Antique Gold Medium,D78E31
1002,Antique Gold Light,ECAE4A
1003,Amberglow,E88A41
1004,Apricot Very Dark,B35723
1005,Cherry Red Medium,8D0821
1006,Cherry Red,A4392A
1007,Chicory Dark,A67652
1008,Chicory Medium,D9B08F
1009,Copper Very Light,EEE0C0
1010,Cinnamon Very Light,F0E5C8
1011,Flesh Very Light,F0E7D0
1012,Chicory Light,F1DEBF
1013,Brick Medium,CF8661
1014,Brick Very Dark,A74A30
1015,Brick Ultra Dark,903C24
1016,Antique Mauve Light,D1A9AF
1017,Antique Mauve Medium,BF949A
1018,Antique Mauve Dark,A07171
1019,Antique Mauve Very Dark,8C5B55
1020,Peony Very Light,ECD0CB
1021,Peony Light,F0C4BC
1022,Peony Medium Light,ECA394
1023,Peony,E2837A
1024,Peony Medium,D26F65
1025,Peony Medium Dark,B74437
1026,Wineberry Very Light,EEDCD1
1027,Rose Wine Medium Dark,B66A61
1028,Raspberry Medium Dark,7A3C3B
1029,Antique Rose Ultra Dark,86103D
1030,Thistle Medium Dark,8178BA
1031,Antique Blue Ultra Light,C0D6DE
1032,Antique Blue Very Light,B0CBD3
1033,Antique Blue Light,99B4C1
1034,Antique Blue Medium,668898
1035,Antique Blue Dark,3D5A63
1036,Antique Blue Very Dark,294B5C
1037,Sea Blue Very Light,E1EBE8
1038,Glacier Blue Medium,8FC1D5
1039,Glacier Blue Medium Dark,67A4BC
1040,Pewter Medium,8D9882
1041,Stone Gray Very Dark,535842
1042,Pine Very Light,C9E2C6
1043,Grass Green Very Light,C1E4B1
1044,Grass Green Ultra Dark,244B1A
1045,Toast Light,CB9E55
1046,Toast,B58031
1047,Cinnamon Light,F4B969
1048,Cinnamon Medium,D2843C
1049,Cinnamon,B46E2B
1050,Tawny Medium Dark,614C2C
1060,Teal Ultra Light,ADD7D9
1062,Teal Very Light,7CB2B8
1064,Teal Light,67A3AE
1066,Teal Medium,2E737D
1068,Teal,1C5E64
1070,Jade Light,78C6B2
1072,Jade Medium Light,5BB59A
1074,Jade Medium,3E9F88
1076,Jade,2C9079
1080,Taupe Light,D5C29E
1082,Taupe Medium Light,B5A483
1084,Taupe,9A8861
1086,Taupe Dark,71603B
1088,Taupe Very Dark,514623
1089,Electric Blue Medium,038DD2
1090,Electric Blue Light,63BAE8
1092,Sea Green Very Light,B2E6E1
1094,Beauty Rose Very Light,F2B1CF
1096,Slate Blue Light,B9D2D9
1098,Crimson Red Light,DF3229
4146,Flesh Medium Light,EBC8A9
5975,Brick Dark,B95F41
8581,Stone Gray,858D73
9046,Christmas Red,BE2716
9159,Glacier Blue,B2D8E5
9575,Brick Medium Light,E9A485
''';

const madeiraCsv = r'''
code,name,color
0101,Off White,FFFCDF
0102,Golden Yellow Very Light,FFFAC1
0103,Lemon Light,FFF78F
0104,Lemon,FFE600
0105,Canary Bright,FFDD00
0106,Lemon Dark,FFCB04
0107,Canary Dark,FAA61A
0108,Topaz,FFCF30
0109,Topaz Light,FFDB74
0110,Topaz Very Light,FFED78
0111,Yellow Light Pale,FFEEBC
0112,Yellow Pale,FFE292
0113,Yellow Medium,FFC313
0114,Tangerine Light,EB9123
0201,Tangerine Medium,F99D33
0202,Tangerine,F68B28
0203,Pumpkin,F5821F
0204,Pumpkin Light,F47920
0205,Burnt Orange,F26529
0206,Bright Orange,F04E23
0207,Burnt Orange Medium,F26522
0208,Burnt Orange Dark,DB4128
0209,Bright Orange Red,ED1C24
0210,Christmas Red Bright,C0272D
0211,Coral Red Very Dark,C4151C
0212,Coral Dark,D2342A
0213,Coral Medium,EF403D
0214,Coral,F26641
0301,Apricot Medium,F68D6F
0302,Apricot,F9AA8F
0303,Coral Light,E9948F
0304,Peach,FABFB7
0305,Peach Light,FCCFBF
0306,Peach Very Light,FEE6D3
0307,Orange Spice Light,F68C3C
0308,Orange Spice Medium,E98024
0309,Orange Spice Dark,D26E22
0310,Copper Light,CB572C
0311,Copper,DD5928
0312,Copper Medium,B00F16
0313,Red Copper,A82A1B
0314,Red Copper Dark,8B0204
0401,Terra Cotta Medium,9F3018
0402,Terra Cotta Medium,B86851
0403,Terra Cotta Light,E09A8B
0404,Salmon Light,F9B5B2
0405,Salmon,F58F92
0406,Salmon Medium,DC595C
0407,Salmon Very Dark,B0053A
0408,Carnation Very Light,F48FA6
0409,Melon Medium,F05B72
0410,Melon Dark,EF3F56
0411,Carnation Dark,ED1846
0412,Carnation Medium,EF3F60
0413,Carnation Light,F16781
0414,Rose Medium,EF7C97
0501,Baby Pink Light,FDDED7
0502,Salmon Very Light,FACACC
0503,Pink Medium,F8B6C1
0504,Rose Light,F3859B
0505,Cranberry Light,E67996
0506,Rose,E44D79
0507,Rose Dark,D11F5C
0508,Rose Very Dark,AD1D54
0509,Raspberry Very Dark,AE294C
0510,Christmas Red,C9243F
0511,Christmas Red Dark,9D0031
0512,Garnet,A70236
0513,Garnet Medium,8F0035
0514,Garnet Dark,71002A
0601,Garnet Very Dark,710024
0602,Mauve Dark,8C2E59
0603,Dusty Rose Ultra Dark,B10060
0604,Mauve,A83B5B
0605,Mauve Medium,E57AA2
0606,Dusty Rose Very Light,F6A2B6
0607,Mauve Light,F9C0CE
0608,Dusty Rose Ultra Very Light,FBD4DA
0609,Dusty Rose Medium,E77287
0610,Dusty Rose Dark,DB597E
0611,Geranium,F05A88
0612,Geranium Pale,F598B1
0613,Cranberry Very Light,F7ADC3
0614,Cranberry Light,F499B8
0701,Cyclamen Pink Light,F067A6
0702,Cyclamen Pink,EE3C96
0703,Cranberry Dark,C61669
0704,Cranberry Very Dark,C4006B
0705,Plum Dark,901B6B
0706,Plum Medium,A2238E
0707,Plum,B31E8E
0708,Plum Light,C63D96
0709,Plum Very Light,DB82B5
0710,Plum Ultra Light,E8A9CC
0711,Violet Light,B282BA
0712,Violet,7C51A1
0713,Lavender Ultra Dark,60489D
0714,Violet Very Dark,4A1E6B
0801,Lavender Light,C7B2D6
0802,Lavender Medium,B09ACA
0803,Lavender Dark,9D7EB9
0804,Lavender Very Dark,74569E
0805,Violet Very Dark,690049
0806,Antique Violet Medium,80646E
0807,Antique Violet Light,C9B1C4
0808,Antique Mauve Very Light,DCB6B8
0809,Antique Mauve Medium,B6798E
0810,Antique Mauve Very Dark,834249
0811,Shell Pink Very Dark,6F1D20
0812,Shell Pink Light,C06574
0813,Shell Pink Very Light,E88C92
0814,Shell Pink Ultra Very Light,FCD4D1
0901,Blue Violet Light,ADC5E7
0902,Blue Violet Medium,6E84C2
0903,Blue Violet Very Dark,304694
0904,Cornflower Blue Very Dark,004688
0905,Cornflower Blue Dark,0061AA
0906,Cornflower Blue Medium,3D88BF
0907,Cornflower Blue Light,7AAFDE
0908,Delft Blue Pale,94CCDC
0909,Delft Blue,93BEE5
0910,Delft Blue Medium,5C9ACD
0911,Delft Blue Dark,0C7EBA
0912,Royal Blue,005DA3
0913,Royal Blue Dark,00519C
0914,Royal Blue Very Dark,034694
1001,Antique Blue Very Light,C9E9EA
1002,Blue Very Light,8BC2DA
1003,Baby Blue Medium,359BC8
1004,Baby Blue Dark,007FB2
1005,Baby Blue Very Dark,00598E
1006,Navy Blue Medium,004071
1007,Navy Blue,00224F
1008,Navy Blue Dark,001A4B
1009,Navy Blue Very Dark,000037
1010,Blue Very Dark,005EA1
1011,Blue Dark,0068A9
1012,Blue Medium,0084B8
1013,Blue Light,7CB0C4
1014,Blue Ultra Very Light,BCD9DE
1101,Turquoise Very Light,AFDEDC
1102,Electric Blue Dark,007DC6
1103,Electric Blue Medium,0095DA
1104,Sky Blue Very Light,BBE4E9
1105,Sky Blue,79BDD6
1106,Wedgewood Light,008FAB
1107,Wedgewood Dark,00719B
1108,Turquoise Dark,0097AD
1109,Teal Green Light,00A2B1
1110,Turquoise,2AA5AA
1111,Turquoise Light,60BBB9
1112,Sea Green Light,A5D9C9
1113,Sea Green Medium,87D1D1
1114,Sea Green Dark,00AD8E
1201,Aquamarine Light,70C7AD
1202,Bright Green,00A787
1203,Aquamarine,008B72
1204,Aquamarine Dark,007569
1205,Jade Very Dark,005B44
1206,Jade Medium,007F49
1207,Jade Light,66C18D
1208,Jade Very Light,B2DDC9
1209,Baby Green Medium,AAC5A7
1210,Nile Green Light,B3DDC0
1211,Nile Green,7FCAA5
1212,Nile Green Medium,53BD8D
1213,Emerald Green Light,18A56F
1214,Emerald Green Medium,009A4E
1301,Emerald Green Dark,007B3C
1302,Emerald Green Very Dark,009057
1303,Christmas Green,006F49
1304,Christmas Green Bright,008A56
1305,Christmas Green Light,0E8347
1306,Kelly Green,26A456
1307,Chartreuse,4CB857
1308,Chartreuse Bright,A5B843
1309,Pistachio Green Very Light,E5F0D4
1310,Pistachio Green Light,73A471
1311,Pistachio Green Medium,568455
1312,Pistachio Green Dark,286C49
1313,Pistachio Green Very Dark,166643
1314,Pistachio Green Ultra Dark,005335
1401,Forest Green,8BAA70
1402,Forest Green Medium,5F915E
1403,Forest Green Dark,417547
1404,Forest Green Very Dark,00613B
1405,Hunter Green Very Dark,005834
1406,Hunter Green Dark,2F5E17
1407,Hunter Green,2A724D
1408,Yellow Green Medium,61914F
1409,Yellow Green Light,B7C894
1410,Parrot Green Light,8FB03E
1411,Parrot Green Medium,729200
1412,Parrot Green Dark,4A8044
1413,Parrot Green Very Dark,447E15
1414,Avocado Green Ultra Light,D1D885
1501,Avocado Green Very Light,A5B05C
1502,Avocado Green Light,79965D
1503,Avocado Green,638B4E
1504,Avocado Green Medium,507442
1505,Avocado Green Dark,2F3929
1506,Black Avocado Green,273123
1507,Avocado Green Very Dark,4C5F39
1508,Green Gray Dark,48511F
1509,Green Gray Medium,8D9578
1510,Green Gray,8C9C7B
1511,Fern Green Very Light,B3C7BE
1512,Fern Green Light,89A48C
1513,Fern Green,779079
1514,Fern Green Dark,3C522F
1601,Pine Green Dark,3C5C2F
1602,Pine Green Medium,466A50
1603,Pine Green,A1B982
1604,Yellow Green Very Light,C3DFA4
1605,Khaki Green Light,A5A159
1606,Khaki Green Medium,93853B
1607,Khaki Green Dark,756434
1608,Moss Green Dark,616500
1609,Moss Green,939300
1610,Olive Green Light,BCAE32
1611,Olive Green Medium,92943C
1612,Olive Green,7F7B3D
1613,Olive Green Dark,6E7134
1614,Olive Green Very Dark,6D653D
1701,Blue Green Light,B4CAB7
1702,Blue Green Medium,86AC9F
1703,Blue Green,418177
1704,Blue Green Dark,237266
1705,Blue Green Very Dark,0E4A44
1706,Gray Green Very Dark,0A5A6A
1707,Gray Green Medium,5B8690
1708,Gray Green Light,B2CBC8
1709,Gray Green Very Light,C9D8DC
1710,Antique Blue Light,77A8C4
1711,Antique Blue Medium,1A83A3
1712,Antique Blue Dark,046989
1713,Pewter Gray Very Dark,403639
1714,Pewter Gray,666C78
1801,Steel Gray Dark,797D89
1802,Steel Gray Light,9499A2
1803,Shell Gray Light,B5A9A6
1804,Pearl Gray Very Light,E2DDDA
1805,Beaver Gray Very Light,CBD3C9
1806,Shell Gray Medium,CBBABB
1807,Shell Gray Medium,A99C9E
1808,Shell Gray Dark,8C8787
1809,Ash Gray Very Light,4C5050
1810,Beaver Brown Ultra Dark,383240
1811,Beaver Gray Very Dark,606559
1812,Beaver Gray Dark,7B7C71
1813,Beaver Gray Medium,8D8E82
1814,Beaver Gray Light,CBCBC4
1901,Brown Gray Very Light,D8D8C9
1902,Brown Gray Light,B6B19B
1903,Beige Gray Dark,8F7F70
1904,Brown Gray Very Dark,4A423F
1905,Beige Gray Ultra Dark,88775B
1906,Mocha Brown Light,B79881
1907,Beige Gray Medium,E3C9AF
1908,Beige Gray Light,EFE0D3
1909,Beige Brown Ultra Very Light,EFCDAF
1910,Beige Brown Very Light,E2B597
1911,Beige Brown Light,B8886E
1912,Beige Brown Medium,906650
1913,Beige Brown Dark,724238
1914,Beige Brown Very Dark,603438
2001,Mocha Brown Very Light,E3DBC9
2002,Mocha Brown Medium,927F65
2003,Mocha Brown Very Dark,5E423A
2004,Black Brown,2A0B0C
2005,Coffee Brown Ultra Dark,5F2629
2006,Coffee Brown Very Dark,44231A
2007,Coffee Brown Dark,63332B
2008,Brown Medium,7B4529
2009,Brown Light,A75534
2010,Brown Very Light,CD7B3A
2011,Tan,CE8B4D
2012,Tan Light,E4B365
2013,Tan Very Light,EFC189
2014,Tan Ultra Very Light,FFE4B8
2101,Cream,FFFDE8
2102,Hazelnut Brown Light,CEAE87
2103,Yellow Beige Dark,B98750
2104,Hazelnut Brown Dark,A77436
2105,Hazelnut Brown Very Dark,82613A
2106,Drab Brown Dark,70513A
2107,Drab Brown,816951
2108,Drab Brown Light,A58B63
2109,Drab Brown Very Light,CEB78A
2110,Mustard Light,B8A779
2111,Mustard,9B8856
2112,Mustard Medium,816F46
2113,Golden Olive Very Dark,765833
2114,Golden Olive Dark,6F5F3C
2201,Golden Olive Medium,8A763B
2202,Golden Olive,A78237
2203,Golden Olive Light,D0A452
2204,Golden Olive Very Light,D0AD68
2205,Yellow Beige Light,F2E8BC
2206,Yellow Beige Medium,DAC38D
2207,Old Gold Very Light,F2DC92
2208,Old Gold Light,DBB969
2209,Old Gold Medium,DAA750
2210,Old Gold Very Dark,BB8632
2211,Topaz Medium,CE832D
2212,Topaz Dark,C4812F
2213,Topaz Very Dark,B16F33
2214,Topaz Ultra Very Dark,A76535
2301,Golden Brown Light,FAA74B
2302,Golden Brown Medium,DF7527
2303,Golden Brown Dark,954235
2304,Mahogany Very Dark,853135
2305,Mahogany Dark,A74232
2306,Mahogany Medium,B95730
2307,Mahogany Very Light,FAA85E
2308,Tawny Light,FFE5CA
2309,Desert Sand Light,E2B69F
2310,Rosewood Light,CB7C6E
2311,Desert Sand Ultra Very Dark,8D5340
2312,Desert Sand Very Dark,CC8D7B
2313,Tawny,FAB493
2314,Tawny Very Light,FFE4CA
2400,Black,000000
2401,Snow White,FFFFFF
2402,Winter White,FFFEF2
2403,Winter White,FEFDF0
2404,Ecru,F3E8D1
2501,Garnet Very Dark,712B2F
2502,Terra Cotta Very Dark,A71C20
2503,Apricot Light,FABEAF
2504,Baby Blue Ultra Very Light,EFF8F1
2505,Apricot Light,005883
2506,Peacock Blue Very Dark,007093
2507,Turquoise Ultra Very Dark,005A6C
2508,Gray Green Dark,3C7C87
2509,Straw Dark,EAAB49
2510,Straw,C49D4C
2511,Straw Light,FFF2BE
2512,Yellow Ultra Pale,FFE9BA
2513,Golden Brown Pale,F4A65D
2514,Straw Very Dark,E08B35
2601,Rosewood Light,A4756A
2602,Golden Brown Dark,682900
2603,Pine Green Dark,455C36
2604,Celadon Green Light,9EC898
2605,Terra Cotta Ultra Very Light,FBBEA7
2606,Garnet Dark,6D0304
2607,Winter White,55002A
2608,Mauve Dark,5D0047
2609,Mauve Medium,86005E
2610,Antique Mauve Light,DFA5AD
2611,Antique Violet Very Light,D6B4B6
2612,Antique Violet Light,B49AAC
2613,Antique Violet Dark,8E738E
2614,Antique Violet Dark,5E445E
2701,Navy Blue Dark,00143F
2702,Cornflower Blue,456AA5
2703,Moss Green Light,D5D53F
2704,Emerald Green Ultra Very Dark,00652E
2705,Aquamarine Dark,007B7E
2706,Sea Green Very Dark,00A88E
2707,Geranium Pale,F386A7
2708,Carnation Dark,ED145A
2709,Violet Very Dark,3D2680
2710,Lavender Ultra Dark,5A4084
2711,Lavender Medium,9A95C9
2712,Lavender Light,F9CBDF
2713,Plum Very Light,DB93C0
2714,Violet Very Dark,731F62
''';

const cosmoCsv = r'''
code,name,color
100,,F4F4F4
101,,F9E9DE
102,,F8DFD7
103A,,F4C7C9
104,,EFA3AF
105,,E57F95
106,,BE374C
107,,B32B41
108,,A82231
110,,FCFCF2
111,,F9E5E9
112,,F2A5CC
113,,EE8ABF
114,,EB60A7
115A,,E63270
116,,D1DD8C
117,,AABE69
118,,769E45
119,,557535
120,,416E36
121,,254628
122,,1C2C1B
126A,,E0A581
127,,DA8765
128,,BE5F42
129,,9A412B
130,,6D3022
131,,58251F
140,,FAF3D5
141,,FBF6C7
142,,FBED9A
143,,FAE376
144A,,F8C354
145,,F6A73A
146,,F27E36
147,,EE6B2F
151,,CBC4B3
152A,,93918A
153A,,7A7A78
154,,696767
155,,45454B
156,,323133
162A,,AFC6D4
163,,94B9D7
164,,6B93BF
165A,,5774A1
166,,365186
167,,2E4277
168,,282B54
169,,1F203B
171A,,C1BCDB
172A,,A69DCE
173,,7C73B7
174,,655AA9
175,,5F50A3
176,,544799
185A,,F5BD99
186,,DA6746
187,,C33F2C
188,,A43328
203,,EE68A4
204,,ED579E
205A,,E8427A
206,,E02C4F
211,,E9F1EF
214,,4F70B3
216,,2D3880
218,,2D2F5E
220,,F7DBE2
221,,F4C1D9
222,,DC80AC
223,,AA427B
224,,91375B
225,,5A1526
226,,4F1426
232,,DAB6B7
233,,CEA7AE
234,,B08294
235,,8F6672
236,,7C474F
240,,CF2448
241A,,B0202F
242,,921B36
245,,611921
246,,6B1828
247,,351D21
252,,92C2CF
253,,598FB0
254,,35588F
261,,C6A2CB
262,,A580BC
263,,6D4C93
264,,624283
265,,673C84
266,,553273
269,,C2DE70
270,,AFD762
271,,8DC64E
272,,63AA44
273,,4D983E
274,,40873D
275,,377E3E
276,,31743D
281,,D3B2D5
282,,A674BA
283,,7D4DA2
284,,723E94
285,,653488
286,,4D2A68
287A,,482A67
297,,FAF5B0
298,,FBF183
299,,F6EF72
300,,FAEC4D
301,,FBE339
302,,FAD532
305,,E2C8A3
306,,D4B592
307,,BC9769
308,,9B6438
309,,855430
310,,573E2F
311,,4F4036
312,,2B2320
316A,,A9CBA8
317,,8FB98E
318,,659971
319,,45754A
320,,2D5333
323,,CCE08B
324,,9CC448
325A,,7DAC3E
326,,609C37
327,,4C8738
328,,3B6C36
329,,326132
333,,B3DDB3
334,,8BC895
335,,5EAD6D
336,,56A265
337,,418751
338,,2A6337
340,,F5BD9A
341,,F6CCA7
342,,E66A5A
343,,E24945
344,,CA2D32
345,,B6232A
346,,AE2229
351,,F8DFD8
352,,F9D1DF
353,,F49DC7
354,,F287BC
364,,EAE9D6
365,,D3D2BB
366,,B2B194
367,,89816B
368,,6C6454
369,,474333
370,,4A3E24
371,,9CC8C7
372,,90C6CF
373,,77B8BE
374,,5A99A6
375,,3D748C
376,,2F5C83
380,,C9B5AC
382,,B69B91
383,,927C6D
384,,765B51
386,,61483D
402,,F6C28B
403,,EF7447
404,,E6532D
405,,DA4125
406,,C03627
410A,,DAEFF6
411,,BDE4F2
412,,9BD2EE
413,,4F8BCD
414A,,3E79C1
415A,,3365B1
423,,DFB5A0
424,,D39D87
425,,A16D5B
426,,74473D
431,,DAA5B7
432A,,D69FB7
433,,B16D8A
434,,8E4E61
435,,713B48
437,,651A28
440,,F6A6A1
441,,F28981
443,,F06051
444A,,F05144
445A,,EC3F35
461,,E1A29A
462,,D28984
463,,BF706B
464,,AE534F
465,,9E3F3D
466,,8F3234
467,,792224
472,,C1AEAE
473,,B19FA2
474,,9B888D
475,,78646C
476,,614B58
477,,3B2E37
478,,36313C
480A,,F4D6E3
481A,,EDB3D7
482,,D677B9
483,,BC4A9B
484A,,A63C8A
485A,,9E2679
486,,802064
499,,F1A8D0
500,,F7F7F7
501,,ED8BC4
502,,E45BAB
503,,D33B92
504,,D73386
505A,,CD2C71
506,,B91D58
520,,D9E1E5
521A,,CDE0E2
522,,B1C9DE
523,,96B6DA
525,,5272B7
526,,4966B1
533A,,A6C49E
534A,,89A98C
535,,608C77
536A,,466457
537,,214331
538,,26362C
551,,C9BCD8
552,,A89CCB
553,,8E83B8
554,,7868A2
555,,564E88
556,,403B71
557,,352E56
561,,BEE5D0
562,,A3D1C2
563,,84B9B3
564,,5C9494
566,,457A88
572,,E7CB98
573,,CDAA6D
574,,C5984B
575A,,B28034
576,,8B6129
577A,,855B2A
578,,714324
600,,101113
601,,2E2A31
602,,15192E
603,,201823
629,,CED78E
630A,,B8CC78
631,,8EAA4B
632,,688E38
633,,517734
634,,435E2E
635A,,395029
636,,324324
637,,2F3F23
652,,D296A3
653,,AA6074
654,,99465A
655,,75262F
656,,522022
662,,929EC5
663,,646FAF
664A,,4F569C
665,,353A7D
667A,,2A2A53
668,,2E2F52
669A,,19192C
671,,B2AF50
673,,858F37
674,,666D2D
675A,,5B5F2A
676,,4A4F2B
681,,DEE0B9
682,,D2D5A1
683,,ABAE71
684,,818751
685,,5E6233
686,,4A4C26
687,,36381E
700,,F6E47B
701,,F4D96A
702,,EBC546
703,,C68030
704,,C1782B
705A,,AE6F29
706,,9A5D26
711,,D8D0BF
712,,C5BFB2
713,,AAA290
714,,908773
715,,786E5B
716,,645B46
717,,615740
718,,443E2B
730,,C0D5DE
731,,98B3C8
732,,819DBB
733,,5E7E9D
734,,465F80
735,,334768
750A,,F6AC89
752,,F5A080
753,,F1734D
754,,ED5031
757,,EC392B
758,,E82D2A
761,,C0A9BC
762,,9C849D
763,,88698A
764,,6C4D71
765,,4F3556
766,,422D47
771,,C8B060
772,,B89B46
773,,A38B35
774,,876C2B
775A,,725727
776,,635025
798,,DD1F2C
800,,C02129
811,,E8ACBE
812,,DD90A5
813,,CE6B8B
814,,BB4170
815,,A42F5B
816A,,9C2B54
820,,D7D27F
821,,C0B65B
822,,A59A3E
823,,888133
825,,6F6B2C
826,,535227
832,,F8D2DD
833,,F4A5BC
834A,,DB6684
836,,E95359
838,,E22C33
842,,9DD5B7
843,,73BE9C
844,,54A181
845,,3C7E61
846,,306753
851,,F0B4AB
852,,FA978F
853,,DF726A
854,,D65650
855,,BE3B39
857,,B82931
858,,A4232A
890,,ACA99C
891,,979283
892,,858177
893,,6C6C66
894,,585550
895,,383633
896,,A9DBD0
897,,8BCDBD
898,,61AD9C
899,,4D9D8B
900,,367B6E
902,,2C675D
921,,B9C8A3
922,,A7B88E
923,,85996C
924,,697E52
925,,485930
926,,344223
927,,2D301B
980,,A7BFC0
981A,,819FA2
982,,597E89
983,,3C5E6A
984,,2B4A53
1000,,E7D6B6
1105,,E06080
1241,,AA163C
1402,,F5A966
2001,,E82670
2002,,B32370
2003,,7B235F
2004,,DAC654
2005,,C6B244
2006,,C5AA33
2007,,D8E266
2008,,E3E73F
2009,,B4AE3F
2010,,CCDE52
2011,,A9D150
2012,,75784D
2013,,636D34
2014,,505C2E
2015,,616E53
2016,,324227
2017,,92B7B8
2018,,809BA5
2019,,3E637E
2020,,535656
2021,,AEE2E9
2022,,74CAE6
2023,,469FC6
2024,,326683
2025,,7DABCB
2026,,5087B0
2027,,3A67B4
2028,,6C677C
2029,,3E3A4E
2030,,281F24
2031,,AE6BA6
2032,,824877
2033,,6F3961
2034,,AC93A6
2035,,5E485A
2036,,A59087
2037,,7C685F
2038,,605042
2039,,6D5D43
2040,,4F3D2E
2041,,474639
2105,,DB4F6E
2111,,F5C2DA
2114,,E93F82
2115,,D9225D
2117,,99B060
2118,,6B8F42
2120,,325930
2129,,95432C
2151,,B2ADA3
2154,,545358
2167,,363D64
2172,,8E87C2
2185,,ECA189
2186,,CB5435
2211,,D8E9DF
2212,,7BA2D2
2214,,3B54A1
2221,,E79DB9
2222,,C96899
2223,,9E3061
2224,,841F4A
2241,,89212B
2242,,B62D53
2245,,711331
2251,,B9DCDD
2253,,5281A9
2262,,8961A8
2281,,C19BC9
2297,,FAF585
2299,,F6F054
2301,,FBD821
2307,,A47348
2310,,76422B
2311,,40271E
2317,,79AB7F
2319,,376541
2323,,BFD771
2341,,EC916F
2343,,DD3B3C
2402,,F29561
2412,,6CAFE0
2424,,BD856F
2480,,EFB7D9
2500,,F5F5F5
2535,,588873
2536A,,2F5A44
2563,,71ADA8
2573,,D5A354
2631,,7A9F3D
2652,,CC7F91
2662,,7A85B7
2664,,3C438A
2702,,D89B31
2762,,8E7193
2835,,D34668
2924,,597037
2981,,75989D
3115,,C81B45
3185,,E88F75
3297,,FBF8A4
3299,,F8E524
3311,,6C372A
3651,,EBC7C7
4300,,71202B
4311,,422520
4792,,31336D
4905,,284D2C
''';

const oldDmcCsv = r'''
code,name,color
White,White,FCFBF8
Ecru,Ecru,F0EADA
000,Blanc White,FFFFFF
208,Lavender-VY DK,945B80
209,Lavender-DK,CE94BA
210,Lavender-MD,ECCFE1
211,Lavender-LT,F3DAE4
221,Shell Pink-VY DK,9C294A
223,Shell Pink-LT,DB8073
224,Shell Pink-VY LT,FFC7B0
225,Shell Pink-ULT VY L,FFF0E4
300,Mahogany-VY DK,8F3926
301,Mahogany-MD,D16654
304,Christmas Red-MD,BC0061
307,Lemon,FFE76D
309,Rose-DP,D62B5B
310,Black,000000
311,Navy Blue-MD,004F61
312,Navy Blue-LT,3A5467
315,Antique Mauve-VY DK,A35A5B
316,Antique Mauve-MD,DC8D8D
317,Pewter Grey,A78B88
318,Steel Grey-LT,C5C6BE
319,Pistachio Grn-VY DK,555F52
320,Pistachio Green-MD,8A9978
321,Christmas Red,E71261
322,Navy Blue-VY LT,516D87
326,Rose-VY DP,BC1641
327,Violet-DK,3D0067
333,Blue Violet-VY DK,7F5482
334,Baby Blue-MD,738CAA
335,Rose,DB244F
336,Navy Blue,244967
340,Blue Violet-MD,A279A4
341,Blue Violet-LT,91B4C5
347,Salmon-VY DK,C22443
349,Coral-DK,DC3D5B
350,Coral-MD,ED455A
351,Coral,FF8087
352,Coral-LT,FF9D90
353,Peach Flesh,FFC4B8
355,Terra Cotta-DK,BD492F
356,Terra Cotta-MD,E2725B
367,Pistachio Green-DK,5F705B
368,Pistachio Green-LT,B5CEA2
369,Pistachio Grn-VY LT,F3FAD1
370,Mustard-MD,B88A57
371,Mustard,C49B64
372,Mustard-LT,CBA26B
400,Mahogany-DK,9D3C27
402,Mahogany-VY LT,FFBEA4
407,Sportsman Flsh-VY D,C2654C
413,Pewter Grey-DK,6D5F5F
414,Steel Grey-DK,A78B88
415,Pearl Grey,DDDDDA
420,Hazel Nut Brown-DK,8C5B2B
422,Hazel Nut Brown-LT,EDAC7B
433,Brown-MD,975414
434,Brown-LT,B26746
435,Brown-VY LT,BB6B39
436,Tan,E79873
437,Tan-LT,EEAB79
444,Lemon-DK,FFB000
445,Lemon-LT,FFFFBE
451,Shell Grey-DK,B3978F
452,Shell Grey-MD,D2B9AF
453,Shell Grey-LT,EBCFB9
469,Avocado Green,74725C
470,Avocado Green-LT,858F6C
471,Avocado Green-VY LT,B0BB8C
472,Avocado Green-ULT L,EEFFB6
498,Christmas Red-LT,BB0061
500,Blue Green-VY DK,2B3929
501,Blue Green-DK,435549
502,Blue Green,869E86
503,Blue Green-MD,C3CEB7
504,Blue Green-LT,CEDDC1
517,Wedgewood-MD,107F87
518,Wedgewood-LT,66949A
519,Sky Blue,C2D1CF
520,Fern Green-DK,374912
522,Fern Green,9FA98E
523,Fern Green-LT,ACB78E
524,Fern Green-VY LT,CDB69E
535,Ash Grey-VY LT,555559
543,Beige Brown-UL VY L,EFD6BC
550,Violet-VY LT,6D1261
552,Violet-MD,925582
553,Violet,A06492
554,Violet-LT,F3CEE1
561,Jade-VY DK,3B604C
562,Jade-MD,618661
563,Jade-LT,B6D4B4
564,Jade-VY LT,D6E6CC
580,Moss Green-DK,006700
581,Moss Green,979831
597,Turquoise,809784
598,Turquoise-LT,D0DFCD
600,Cranberry-VY DK,D0396A
601,Cranberry-DK,DE3969
602,Cranberry-MD,E7547A
603,Cranberry,FF738C
604,Cranberry-LT,FFBDCA
605,Cranberry-VY LT,FFCFD6
606,Bright Orange-Red,FF0000
608,Bright Orange,FF5B00
610,Drab Brown-VY DK,976854
611,Drab Brown-DK,9E6D5B
612,Drab Brown-MD,CB9867
613,Drab Brown-LT,DBB07A
632,Desert Sand-ULT VY DK,A24D34
640,Beige Grey-VY DK,A3A39D
642,Beige Grey-DK,AEB0AA
644,Beige Grey-MD,E0E0D7
645,Beaver Grey-VY DK,717171
646,Beaver Grey-DK,797979
647,Beaver Grey-MD,BEBEB9
648,Beaver Grey-LT,CACACA
666,Christmas Red-LT,D52756
676,Old Gold-LT,FFCE9E
677,Old Gold-VY LT,FFE7B6
680,Old Gold-DK,D18C67
699,Chirstmas Green,005B06
700,Christmas Green-BRT,00602F
701,Christmas Green-LT,4F6C45
702,Kelly Green,4F7942
703,Chartreuse,79904C
704,Chartreuse-BRT,A5A467
712,Cream,F5F0DB
718,Plum,DB3779
720,Orange Spice-DK,C8242B
721,Orange Spice-MD,FF7361
722,Orange Spice-LT,FF926D
725,Topaz,FFC87C
726,Topaz-LT,FFE080
727,Topaz-VY LT,FFEBA8
729,Old Gold-MD,F3B080
730,Olive Green-VY DK,846600
731,Olive Green-DK,8C6700
732,Olive Green,916800
733,Olive Green-MD,CE9B61
734,Olive Green-LT,DDA66B
738,Tan-VY LT,F4C38B
739,Tan-ULT VY LT,F4E9CA
740,Tangerine,FF8313
741,Tangerine-MD,FF8E04
742,Tangerine-LT,FFB755
743,Yellow-MD,FFE692
744,Yellow-PALE,FFEFAA
745,Yellow-LT PALE,FFF0C5
746,Off White,F6EADB
747,Sky Blue-VY LT,F0F7EF
754,Peach Flesh-LT,FBE3D1
758,Terra Cotta-VY LT,FFB193
760,Salmon,F9A092
761,Salmon-LT,FFC9BC
762,Pearl Grey-VY LT,E8E8E5
772,Pine Green--LT,E7F9CB
775,Baby Blue-VY LT,F7F6F8
776,Pink-MD,FFB1AE
778,Antique Mauve-VY LT,FFC7B8
780,Topaz-ULT VY DK,B5622E
781,Topaz-VY DK,B56B38
782,Topaz-DK,CC7742
783,Topaz-MD,E19255
791,Cornflower Blue-VYD,47375D
792,Cornflower Blue-DK,616180
793,Cornflower Blue-MD,938BA4
794,Cornflower Blue-LT,BBD0DA
796,Royal Blue-DK,1E3A5F
797,Royal Blue,1E4263
798,Delft-DK,67738D
799,Delft-MD,849CB6
800,Delft-PALE,E9EEE9
801,Coffee Brown-DK,7B4714
806,Peacock Blue-DK,1E8285
807,Peacock Blue,80A7A0
809,Delft,BEC1CD
813,Blue-LT,AFC3CD
814,Garnet-DK,A20058
815,Garnet-MD,A6005B
816,Garnet,B3005B
817,Coral Red-VY DK,DB1855
818,Baby Pink,FFEAEB
819,Baby Pink-LT,F8F7DD
820,Royal Blue-VY DK,1E3655
822,Beige Grey-LT,F2EADB
823,Navy Blue-DK,000049
824,Blue-VY DK,476174
825,Blue-DK,556C80
826,Blue-MD,738A99
827,Blue-VY LT,D5E7E8
828,Blue-ULT VY LT,EDF7EE
829,Golden Olive-VY DK,825A08
830,Golden Olive-DK,885F12
831,Golden Olive-MD,906712
832,Golden Olive,B27737
833,Golden Olive-LT,DBB680
834,Golden Olive-VY LT,F2D18E
838,Beige Brown-VY DK,5E381B
839,Beige Brown-DK,6D4227
840,Beige Brown-MD,80551E
841,Beige Brown-LT,BC866B
842,Beige Brown-VY LT,DBC2A4
844,Beaver Brown -ULT D,6B6766
869,Hazel Nut Brn-VY DK,995C30
890,Pistachio Grn-ULT D,4F564C
891,Carnation-DK,F13154
892,Carnation-MD,F95A61
893,Carnation-LT,F3959D
894,Carnation-VY LT,FFC2BF
895,Hunter Green-VY DK,595C4E
898,Coffee Brown-VY DK,763713
899,Rose-MD,E96D73
900,Burnt Orange-DK,CE2B00
902,Granet-VY DK,8A184D
904,Parrot Green-VY DK,4E5F39
905,Parrot Green-DK,627739
906,Parrot Green-MD,8FA359
907,Parrot Green-LT,B9C866
909,Emerald Green-VY DK,316955
910,Emerald Green-DK,30745B
911,Emerald Green-MD,318061
912,Emerald Green-LT,739E73
913,Nile Green-MD,99BC95
915,Plum-DK,AA185B
917,Plum-MD,AB165F
918,Red Copper-DK,A8444C
919,Red Copper,B44B52
920,Copper-MD,C55E58
921,Copper,CE675B
922,Copper-LT,ED8673
924,Grey Green--VY DK,566364
926,Grey Green-LT,607473
927,Grey Green-LT,C8C6C2
928,Grey Green--VY LT,E1E0D8
930,Antique Blue-DK,667A8C
931,Antique Blue-MD,7C8791
932,Antique Blue-LT,B6BAC2
934,Black Avocado Green,3E3B28
935,Avocado Green-DK,433F2F
936,Avocado Green--VY D,454531
937,Avocado Green-MD,495637
938,Coffee Brown-ULT DK,632710
939,Navy Blue-Vy DK,000031
943,Aquamarine-MD,00A275
945,Flesh-MD,FFCEA4
946,Burnt Orange-MD,F44900
947,Burnt Orange,FF5B00
948,Peach Flesh-VY LT,FFF3E7
950,Sportsman Flesh,EFA27F
951,Flesh,FFE5BC
954,Nile Green,AAD5A4
955,Nile Green-LT,D6E6CC
956,Geranium,FF6D73
957,Gernanium-PALE,FFCCD0
958,Sea Green-DK,00A082
959,Sea Green-MD,ABCEB1
961,Dusty Rose-DK,F36C7B
962,Dusty Rose-MD,FD868D
963,Dusty Rose-ULT VY L,FFE9E9
964,Sea Green-LT,D0E0D2
966,Baby Green-MD,CED5B0
970,Pumpkin-LT,FF7518
971,Pumpkin,FF6A00
972,Canary-DP,FF9200
973,Canary-BRT,FFC243
975,Golden Brown-DK,9E4312
976,Golden Brown-MD,F68D39
977,Golden Brown-LT,FFA449
986,Forest Green-VY DK,3A5241
987,Forest Green-DK,536149
988,Forest Green-MD,86916E
989,Forest Green,86996E
991,Aquamarine-DK,2F5B49
992,Aquamarine,92B7A5
993,Aquamarine-LT,C0E0C8
995,Electric Blue-DK,007B86
996,Electric Blue-MD,AADEE1
3011,Khaki Green-DK,7B5B40
3012,Khaki Green-MD,AA8667
3013,Khaki Green-LT,D0C3A4
3021,Brown Grey-VY DK,735B5D
3022,Brown Grey-MD,ACACAA
3023,Brown Grey-LT,C6BEAD
3024,Brown Grey-VY LT,D2D0CD
3031,Mocha Brown-VY DK,543817
3032,Mocha Brown-MD,BC9C78
3033,Mocha Brown-VY LT,EFDBBE
3041,Antique Violet-MD,BE9BA7
3042,Antique Violet-LT,E1CDC8
3045,Yellow Beige-DK,D89769
3046,Yellow Beige-MD,E5C18B
3047,Yellow Beige-LT,FFECD3
3051,Green Grey-DK,554900
3052,Green Grey--MD,898D72
3053,Green Grey,BBB394
3064,Sportsman Flsh-VY D,C2654C
3072,Beaver Grey-VY LT,E9E9DF
3078,Golden Yellow-VY LT,FFFFDC
3325,Baby Blue-LT,CAE2E5
3326,Rose-LT,FF9D96
3328,Salmon-DK,BC4055
3340,Apricot-MD,FF7B67
3341,Apricot,FFACA2
3345,Hunter Green-DK,616452
3346,Hunter Green,78866B
3347,Yellow Green-MD,809873
3348,Yellow Green-LT,E1F9BE
3350,Dusty Rose-ULT DK,C94F5B
3354,Dusty Rose-LT,FFD6D1
3362,Pine Green-DK,605F54
3363,Pine Green-MD,747F60
3364,Pine Green,A1A787
3371,Black Brown,532510
3607,Plum-LT,E74F86
3608,Plum-VY LT,F798B6
3609,Plum-ULT LT,FFD6E5
3685,Mauve-DK,A1354F
3687,Mauve,CB4E61
3688,Mauve-MD,FA9790
3689,Mauve-LT,FFD5D8
3705,Melon-DK,FF555B
3706,Melon-MD,FF806D
3708,Melon-LT,FED4DB
3712,Salmon-MD,E6656B
3713,Salmon-VY LT,FDE5D9
3716,Dusty Rose-VY LT,FFD3D4
3721,Shell Pink-DK,B84B4D
3722,Shell Pink-MD,B85958
3726,Antique Mauve-DK,C3767B
3727,Antique Mauve-LT,FFC7C4
3731,Dusty Rose-VY DK,D15D67
3733,Dusty Rose,FF9A94
3740,Antique Violet-DK,9C7D85
3743,Antique Violet-VY L,EBEBE7
3746,Blue Violet-DK,9566A2
3747,Blue Violet-VY LT,E6ECE8
3750,Antique Blue-VY DK,0C5B6C
3752,Antique Blue-VY LT,C2D1CE
3753,Ant. Blue-ULT VY LT,EDF7F7
3755,Baby Blue,9EB0CE
3756,Baby Blue-ULT VY LT,F8F8FC
3760,Wedgewood,668E98
3761,Sky Blue-LT,E3EAE6
3765,Peacock Blue-VY DK,188086
3766,Peacock Blue-LT,18656F
3768,Grey Green-DK,5C6E6C
3770,Flesh-VY LT,FFFAE0
3772,Desert Sand-VY DK,AD533E
3773,Sportsman Flsh-MD,E78667
3774,Sportsman Flsh-VY L,FFDCC1
3776,Mahogony-LT,DD6D5B
3777,Terra Cotta-VY DK,BF4024
3778,Terra Cotta-LT,ED7A64
3779,Ter. Cotta-ULT VY L,FFB198
3781,Mocha Brown-DK,71472A
3782,Mocho Brown-LT,CEAF90
3787,Brown Grey-DK,8B6D73
3790,Beige Grey-ULT DK,8C756D
3799,Pewter Grey-VY DK,514C53
3801,V DK Melon,E74967
3802,V DK Antique Mauve,714149
3803,DK Mauve,AB3357
3804,DK Cyclamen Pink,E02876
3805,Cyclamen Pink,F3478B
3806,LT Cyclamen Pink,FF8CAE
3807,Cornflower Blue,60678C
3808,Ultra V DK Turquoise,366970
3809,V DK Turquoise,3F7C85
3810,DK Turquoise,488E9A
3811,V LT Turquoise,BCE3E6
3812,V DK Seagreen,2F8C84
3813,LT Blue Green,B2D4BD
3814,Aquamarine,508B7D
3815,DK Celadon Green,477759
3816,Celadon Green,65A57D
3817,LT Celadon Green,99C3AA
3818,Ultra V DK Emerald Greene,115A3B
3819,LT Moss Green,E0E868
3820,DK Straw,DFB65F
3821,Straw,F3CE75
3822,LT Straw,F6DC98
3823,Ultra Pale Yellow,FFFDE3
3824,LT Apricot,FECDC2
3825,Pale Pumpkin,FDBD96
3826,Golden Brown,AD7239
3827,Pale Golden Brown,F7BB77
3828,Hazelnut Brown,B78B61
3829,V DK Old Gold,A98204
3830,Terra Cotta,BC5544
3831,DK Raspberry,B32F48
3832,MD Raspberry,DB556E
3833,LT Raspberry,EA8699
3834,DK Grape,72375D
3835,MD Grape,946083
3836,LT Grape,BA91AA
3837,Ultra DK Lavender,6C3A6E
3838,DK Lavender Blue,5C7294
3839,MD Lavender Blue,7B8EAB
3840,LT Lavender Blue,B0C0DA
3841,Pale Baby Blue,CDDFED
3842,DK Wedgwood,32667C
3843,Electric Blue,14AAD0
3844,DK Bright Turquoise,12AEBA
3845,MD Bright Turquoise,04C4CA
3846,LT Bright Turquoise,06E3E6
3847,DK Teal Green,347D75
3848,MD Teal Green,559392
3849,LT Teal Green,52B3A4
3850,DK Bright Green,378477
3851,LT Bright Green,49B3A1
3852,V DK Straw,CD9D37
3853,DK Autumn Gold,F29746
3854,MD Autumn Gold,F2AF68
3855,LT Autumn Gold,FAD396
3856,Ultra V LT Mahogany,FFD3B5
3857,DK Rosewood,68251A
3858,MD Rosewood,964A3F
3859,LT Rosewood,BA8B7C
3860,Cocoa,7D5D57
3861,LT Cocoa,A68881
3862,DK Mocha Beige,8A6E4E
3863,MD Mocha Beige,A4835C
3864,LT Mocha Beige,CBB69C
3865,Winter White,F9F7F1
3866,Ultra V LT Mocha Brown,FAF6F0
''';

const cstitchAnchorCsv = r'''
code,name,color
1,,FFFFFF
2,,EDECED
6,,EBB1A7
8,,E48D8A
9,,DB7475
10,,D54B4F
11,,D4483D
13,,940807
19,,84031A
20,,580514
22,,3C0510
23,,EBB2BA
24,,E18C9A
25,,D75D7C
26,,DA4B71
27,,DA466C
28,,D53155
29,,BF071C
31,,DD5978
33,,DB334A
35,,D82333
36,,D67985
38,,D72D4C
39,,A70B1A
40,,D72E59
41,,CD173D
42,,A2071D
43,,67040D
44,,470307
45,,3D0307
46,,AC0316
47,,800319
48,,E1B5C4
49,,D393A7
50,,DC6792
52,,850E4F
54,,8B1052
55,,D8497A
57,,C41749
59,,7C1216
60,,D06A94
62,,BE2E69
63,,AC0E3E
65,,74102A
66,,D46091
68,,B13973
69,,6F072B
70,,350C2F
72,,2F0922
73,,DAA3B7
74,,D07B97
75,,C45479
76,,B03356
77,,7F133E
78,,6F0D30
85,,B76D9C
86,,A74480
87,,A22B6C
88,,860F50
89,,8C1153
90,,9B588B
92,,671B60
94,,500C43
95,,C78FB2
96,,B1548B
97,,88447F
98,,743576
99,,6E2B6D
100,,571B5D
101,,3A124E
102,,230E40
103,,D5AECA
108,,A28BB7
109,,705994
110,,523983
111,,371B64
112,,271458
117,,5D7EB6
118,,444C92
119,,232675
120,,94B1D3
121,,4E669F
122,,213870
123,,0B1C4E
127,,090D20
128,,AFC5DD
129,,638CBC
130,,5272AE
131,,2B3F85
132,,043683
133,,022D76
134,,021E57
136,,35609C
137,,1A3D86
139,,012A6C
140,,5A81B6
142,,194A95
143,,022E7A
144,,83A9CF
145,,5A7AB0
146,,255BA3
147,,0C367F
148,,0B1F51
149,,011242
150,,021238
152,,050D26
158,,A1B6AE
159,,799CC4
160,,76A3CD
161,,32679D
162,,013C74
164,,012E64
167,,619FA7
168,,357C9A
169,,015683
170,,014165
175,,7796C5
176,,4B619C
177,,293578
178,,0C2766
185,,82BFB9
186,,4FA49C
187,,228C7A
188,,026D66
189,,02685A
203,,6BA478
204,,5B9B71
205,,207248
206,,7CB08D
208,,457D52
209,,387D50
210,,1C6130
211,,0E562F
212,,054721
213,,ACC5AB
214,,739E76
215,,4A7C57
216,,31634C
217,,235339
218,,113E25
225,,6F9F5C
226,,4E8D47
227,,07632A
228,,01541B
229,,01551B
230,,024E35
231,,B7A6A2
232,,898281
233,,6B5D62
234,,B9BBB8
235,,585E6D
236,,30333C
238,,598E31
239,,1C6317
240,,C6DFB8
241,,5A9A70
242,,669B5D
243,,5C9058
244,,347B3A
245,,07561D
246,,013D12
253,,C1D17A
254,,A7B953
255,,5F7D1B
256,,426F19
257,,235F17
258,,245F17
259,,CADBAD
260,,C2C5A8
261,,60864B
262,,384E25
263,,243D1B
264,,9AAF72
265,,82984E
266,,597629
267,,435815
268,,25531A
269,,112708
271,,ECD6D9
273,,302C24
274,,96A8A4
275,,F1E7AB
276,,D6C4A9
277,,603A11
278,,D0CB55
279,,949F28
280,,7A721C
281,,3D510F
288,,EDD552
289,,EECE3E
290,,F5C304
291,,F5C404
292,,E8DB85
293,,EED861
295,,EBC843
297,,EFB415
298,,ECA40A
300,,F0D477
301,,ECC03E
302,,E89723
303,,E17607
304,,DC5003
305,,E7B332
306,,C17B1E
307,,A75A11
308,,8C400D
309,,682607
310,,4C1807
311,,E0AB63
313,,E29046
314,,DF6019
316,,DB3A0A
323,,DE5835
324,,D4340F
326,,951808
328,,DF6056
329,,DD472D
330,,DD391A
332,,DD2A0C
333,,DC220A
334,,B80317
335,,CB0209
336,,CF8267
337,,B9583D
338,,A8391F
339,,90240F
340,,6D1809
341,,64170A
342,,BBA6C9
343,,7A91A7
347,,BA784C
349,,833015
351,,5D1407
352,,4A0E07
355,,62210D
357,,3F1A0E
358,,482613
359,,33180C
360,,35180C
361,,D8AB64
362,,BC7B34
363,,BA6C23
365,,7B3309
366,,D4AD7C
367,,CC9E66
368,,B87B4D
369,,8D4B23
370,,6A2C10
371,,5E230E
372,,C5A980
373,,B18952
374,,7A4726
375,,634124
376,,AE927E
378,,7F5743
379,,6D4432
380,,2E150C
381,,26100A
382,,140705
386,,F2DE8F
387,,D4BFA4
388,,BEAA8F
390,,C8B79E
391,,B7A28A
392,,8E7C65
393,,594A3E
397,,CCCABE
398,,978F90
399,,868185
400,,4A4D5C
401,,242326
403,,0A0608
410,,015FAE
433,,0C89CB
681,,33451D
683,,062E19
778,,D4B29A
779,,274F5C
830,,B2AA9A
831,,968972
832,,756443
842,,ABAE7E
843,,777C3A
844,,56561E
845,,42471C
846,,1B2508
847,,ACBBB3
848,,849999
849,,859A9A
850,,43656F
851,,42636D
852,,D2C696
853,,949066
854,,867741
855,,887842
856,,56551B
858,,7D8869
859,,65764E
860,,4E613B
861,,325026
862,,213A1F
868,,C38469
869,,9F8F9C
870,,7E6685
871,,412842
872,,3A233D
873,,271121
874,,C6A165
875,,729C7F
876,,487761
877,,356755
878,,1E5035
879,,06432D
880,,D1BBA8
881,,D0B59D
882,,BE836A
883,,8F4830
884,,7E2610
885,,DBCEA6
886,,BBB270
887,,A39753
888,,684D24
889,,48270F
890,,CA984D
891,,C9984D
892,,D5B7AC
893,,CD9794
894,,C27174
895,,BD5560
896,,701D26
897,,4D0811
898,,624B2D
899,,AB9582
900,,A1A294
901,,84400C
903,,715F41
904,,54402E
905,,3A281B
906,,462F18
907,,976F13
914,,8E5948
920,,708C96
921,,3F606E
922,,254551
923,,00360E
924,,34410C
925,,DA2C09
926,,DED2C4
928,,8CB7BA
933,,C8B4A1
936,,40190F
939,,4E6B97
940,,244387
941,,152E6B
942,,DBBA90
943,,AA7640
944,,582B10
945,,988C51
956,,BAB38F
968,,CFA2AA
969,,BF859B
970,,8C2C4D
972,,680731
975,,93B2C3
976,,7C9AB0
977,,3B669C
978,,3A6090
979,,194377
1001,,A63E0B
1002,,C35315
1003,,B04425
1004,,801909
1005,,640314
1006,,7A0319
1007,,754237
1008,,AB7D68
1009,,E6D9BA
1010,,DEC3AA
1011,,E4CDB6
1012,,DAB99E
1013,,92432E
1014,,760F09
1015,,620407
1016,,AC6F84
1017,,A25D72
1018,,733743
1019,,582125
1020,,DAB3B8
1021,,D2999C
1022,,C96F69
1023,,B84643
1024,,AD3328
1025,,96090C
1026,,DDC5C4
1027,,883246
1028,,570625
1029,,4D082E
1030,,4C3F86
1031,,B9CCD4
1032,,A4B8C3
1033,,8199AE
1034,,47657C
1035,,112339
1036,,10233F
1037,,D1D3D5
1038,,779DC1
1039,,36839C
1040,,747976
1041,,232D26
1042,,588D30
1043,,01370F
1044,,023510
1045,,975724
1046,,863C0F
1047,,C77133
1048,,88320F
1049,,722009
1050,,000000
1060,,8FB4AE
1062,,6BA0A0
1064,,4C8E89
1066,,166C61
1068,,07514D
1070,,85BAB6
1072,,54A39A
1074,,2A8F7B
1076,,03685B
1080,,C1A578
1082,,A78F60
1084,,846D45
1086,,432C15
1088,,2D180D
1089,,0672BB
1090,,319AD4
1092,,9FD1CE
1094,,DA5F8A
1096,,90AEC2
1098,,B20818
4146,,D2A08A
5975,,7C200F
8581,,707166
9046,,950414
9159,,87ACCA
9575,,D27D63
''';
