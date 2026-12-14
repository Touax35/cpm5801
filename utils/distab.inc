; Made by tools/mkdistab.py from lh5801.csv: do not edit.

dis_mn:
        .ascii  "???"
        .ascii  "ADC"
        .ascii  "ADI"
        .ascii  "ADR"
        .ascii  "AEX"
        .ascii  "AM0"
        .ascii  "AM1"
        .ascii  "AND"
        .ascii  "ANI"
        .ascii  "ATP"
        .ascii  "ATT"
        .ascii  "BCH"
        .ascii  "BCR"
        .ascii  "BCS"
        .ascii  "BHR"
        .ascii  "BHS"
        .ascii  "BII"
        .ascii  "BIT"
        .ascii  "BVR"
        .ascii  "BVS"
        .ascii  "BZR"
        .ascii  "BZS"
        .ascii  "CDV"
        .ascii  "CIN"
        .ascii  "CPA"
        .ascii  "CPI"
        .ascii  "DCA"
        .ascii  "DCS"
        .ascii  "DEC"
        .ascii  "DRL"
        .ascii  "DRR"
        .ascii  "EAI"
        .ascii  "EOR"
        .ascii  "HLT"
        .ascii  "INC"
        .ascii  "ITA"
        .ascii  "JMP"
        .ascii  "LDA"
        .ascii  "LDE"
        .ascii  "LDI"
        .ascii  "LDX"
        .ascii  "LIN"
        .ascii  "LOP"
        .ascii  "NOP"
        .ascii  "OFF"
        .ascii  "ORA"
        .ascii  "ORI"
        .ascii  "POP"
        .ascii  "PSH"
        .ascii  "RDP"
        .ascii  "REC"
        .ascii  "RIE"
        .ascii  "ROL"
        .ascii  "ROR"
        .ascii  "RPU"
        .ascii  "RPV"
        .ascii  "RTI"
        .ascii  "RTN"
        .ascii  "SBC"
        .ascii  "SBI"
        .ascii  "SDE"
        .ascii  "SDP"
        .ascii  "SEC"
        .ascii  "SHL"
        .ascii  "SHR"
        .ascii  "SIE"
        .ascii  "SIN"
        .ascii  "SJP"
        .ascii  "SPU"
        .ascii  "SPV"
        .ascii  "STA"
        .ascii  "STX"
        .ascii  "TIN"
        .ascii  "TTA"
        .ascii  "VCR"
        .ascii  "VCS"
        .ascii  "VEJ"
        .ascii  "VHR"
        .ascii  "VHS"
        .ascii  "VMJ"
        .ascii  "VVS"
        .ascii  "VZR"
        .ascii  "VZS"

dis_fa:
        .dw     dis_f0
        .dw     dis_f1
        .dw     dis_f2
        .dw     dis_f3
        .dw     dis_f4
        .dw     dis_f5
        .dw     dis_f6
        .dw     dis_f7
        .dw     dis_f8
        .dw     dis_f9
        .dw     dis_f10
        .dw     dis_f11
        .dw     dis_f12
        .dw     dis_f13
        .dw     dis_f14
        .dw     dis_f15
        .dw     dis_f16
        .dw     dis_f17
        .dw     dis_f18
        .dw     dis_f19
        .dw     dis_f20
        .dw     dis_f21
        .dw     dis_f22
        .dw     dis_f23
        .dw     dis_f24
        .dw     dis_f25
        .dw     dis_f26
        .dw     dis_f27
        .dw     dis_f28
        .dw     dis_f29
        .dw     dis_f30
        .dw     dis_f31
        .dw     dis_f32
        .dw     dis_f33
        .dw     dis_f34
        .dw     dis_f35
        .dw     dis_f36
        .dw     dis_f37
        .dw     dis_f38
        .dw     dis_f39
        .dw     dis_f40
        .dw     dis_f41
        .dw     dis_f42

dis_f0: .db     0
dis_f1: .ascii  "#$"
        .db     0
dis_f2: .ascii  "#(@)"
        .db     0
dis_f3: .ascii  "#(@),#$"
        .db     0
dis_f4: .ascii  "#(U)"
        .db     0
dis_f5: .ascii  "#(U),#$"
        .db     0
dis_f6: .ascii  "#(X)"
        .db     0
dis_f7: .ascii  "#(X),#$"
        .db     0
dis_f8: .ascii  "#(Y)"
        .db     0
dis_f9: .ascii  "#(Y),#$"
        .db     0
dis_f10: .ascii  "$"
        .db     0
dis_f11: .ascii  "%"
        .db     0
dis_f12: .ascii  "(@)"
        .db     0
dis_f13: .ascii  "(@),#$"
        .db     0
dis_f14: .ascii  "(U)"
        .db     0
dis_f15: .ascii  "(U),#$"
        .db     0
dis_f16: .ascii  "(X)"
        .db     0
dis_f17: .ascii  "(X),#$"
        .db     0
dis_f18: .ascii  "(Y)"
        .db     0
dis_f19: .ascii  "(Y),#$"
        .db     0
dis_f20: .ascii  "<"
        .db     0
dis_f21: .ascii  ">"
        .db     0
dis_f22: .ascii  "@"
        .db     0
dis_f23: .ascii  "A"
        .db     0
dis_f24: .ascii  "A,#$"
        .db     0
dis_f25: .ascii  "P"
        .db     0
dis_f26: .ascii  "S"
        .db     0
dis_f27: .ascii  "S,#@"
        .db     0
dis_f28: .ascii  "U"
        .db     0
dis_f29: .ascii  "UH"
        .db     0
dis_f30: .ascii  "UH,#$"
        .db     0
dis_f31: .ascii  "UL"
        .db     0
dis_f32: .ascii  "UL,#$"
        .db     0
dis_f33: .ascii  "X"
        .db     0
dis_f34: .ascii  "XH"
        .db     0
dis_f35: .ascii  "XH,#$"
        .db     0
dis_f36: .ascii  "XL"
        .db     0
dis_f37: .ascii  "XL,#$"
        .db     0
dis_f38: .ascii  "Y"
        .db     0
dis_f39: .ascii  "YH"
        .db     0
dis_f40: .ascii  "YH,#$"
        .db     0
dis_f41: .ascii  "YL"
        .db     0
dis_f42: .ascii  "YL,#$"
        .db     0

        .ifdef  AS_TAB
as_n    =       291
as_tab:
        .db     1,4,1,0x23  ; ADC #(U)
        .db     1,6,1,0x03  ; ADC #(X)
        .db     1,8,1,0x13  ; ADC #(Y)
        .db     7,4,1,0x29  ; AND #(U)
        .db     7,6,1,0x09  ; AND #(X)
        .db     7,8,1,0x19  ; AND #(Y)
        .db     17,4,1,0x2F  ; BIT #(U)
        .db     17,6,1,0x0F  ; BIT #(X)
        .db     17,8,1,0x1F  ; BIT #(Y)
        .db     24,4,1,0x27  ; CPA #(U)
        .db     24,6,1,0x07  ; CPA #(X)
        .db     24,8,1,0x17  ; CPA #(Y)
        .db     26,4,1,0xAC  ; DCA #(U)
        .db     26,6,1,0x8C  ; DCA #(X)
        .db     26,8,1,0x9C  ; DCA #(Y)
        .db     27,4,1,0x2C  ; DCS #(U)
        .db     27,6,1,0x0C  ; DCS #(X)
        .db     27,8,1,0x1C  ; DCS #(Y)
        .db     29,6,1,0xD7  ; DRL #(X)
        .db     30,6,1,0xD3  ; DRR #(X)
        .db     32,4,1,0x2D  ; EOR #(U)
        .db     32,6,1,0x0D  ; EOR #(X)
        .db     32,8,1,0x1D  ; EOR #(Y)
        .db     37,4,1,0x25  ; LDA #(U)
        .db     37,6,1,0x05  ; LDA #(X)
        .db     37,8,1,0x15  ; LDA #(Y)
        .db     45,4,1,0x2B  ; ORA #(U)
        .db     45,6,1,0x0B  ; ORA #(X)
        .db     45,8,1,0x1B  ; ORA #(Y)
        .db     58,4,1,0x21  ; SBC #(U)
        .db     58,6,1,0x01  ; SBC #(X)
        .db     58,8,1,0x11  ; SBC #(Y)
        .db     70,4,1,0x2E  ; STA #(U)
        .db     70,6,1,0x0E  ; STA #(X)
        .db     70,8,1,0x1E  ; STA #(Y)
        .db     1,14,0,0x23  ; ADC (U)
        .db     1,16,0,0x03  ; ADC (X)
        .db     1,18,0,0x13  ; ADC (Y)
        .db     7,14,0,0x29  ; AND (U)
        .db     7,16,0,0x09  ; AND (X)
        .db     7,18,0,0x19  ; AND (Y)
        .db     17,14,0,0x2F  ; BIT (U)
        .db     17,16,0,0x0F  ; BIT (X)
        .db     17,18,0,0x1F  ; BIT (Y)
        .db     24,14,0,0x27  ; CPA (U)
        .db     24,16,0,0x07  ; CPA (X)
        .db     24,18,0,0x17  ; CPA (Y)
        .db     26,14,0,0xAC  ; DCA (U)
        .db     26,16,0,0x8C  ; DCA (X)
        .db     26,18,0,0x9C  ; DCA (Y)
        .db     27,14,0,0x2C  ; DCS (U)
        .db     27,16,0,0x0C  ; DCS (X)
        .db     27,18,0,0x1C  ; DCS (Y)
        .db     29,16,0,0xD7  ; DRL (X)
        .db     30,16,0,0xD3  ; DRR (X)
        .db     32,14,0,0x2D  ; EOR (U)
        .db     32,16,0,0x0D  ; EOR (X)
        .db     32,18,0,0x1D  ; EOR (Y)
        .db     37,14,0,0x25  ; LDA (U)
        .db     37,16,0,0x05  ; LDA (X)
        .db     37,18,0,0x15  ; LDA (Y)
        .db     45,14,0,0x2B  ; ORA (U)
        .db     45,16,0,0x0B  ; ORA (X)
        .db     45,18,0,0x1B  ; ORA (Y)
        .db     58,14,0,0x21  ; SBC (U)
        .db     58,16,0,0x01  ; SBC (X)
        .db     58,18,0,0x11  ; SBC (Y)
        .db     70,14,0,0x2E  ; STA (U)
        .db     70,16,0,0x0E  ; STA (X)
        .db     70,18,0,0x1E  ; STA (Y)
        .db     1,29,0,0xA2  ; ADC UH
        .db     1,31,0,0x22  ; ADC UL
        .db     1,34,0,0x82  ; ADC XH
        .db     1,36,0,0x02  ; ADC XL
        .db     1,39,0,0x92  ; ADC YH
        .db     1,41,0,0x12  ; ADC YL
        .db     24,29,0,0xA6  ; CPA UH
        .db     24,31,0,0x26  ; CPA UL
        .db     24,34,0,0x86  ; CPA XH
        .db     24,36,0,0x06  ; CPA XL
        .db     24,39,0,0x96  ; CPA YH
        .db     24,41,0,0x16  ; CPA YL
        .db     28,29,1,0x62  ; DEC UH
        .db     28,31,0,0x62  ; DEC UL
        .db     28,34,1,0x42  ; DEC XH
        .db     28,36,0,0x42  ; DEC XL
        .db     28,39,1,0x52  ; DEC YH
        .db     28,41,0,0x52  ; DEC YL
        .db     34,29,1,0x60  ; INC UH
        .db     34,31,0,0x60  ; INC UL
        .db     34,34,1,0x40  ; INC XH
        .db     34,36,0,0x40  ; INC XL
        .db     34,39,1,0x50  ; INC YH
        .db     34,41,0,0x50  ; INC YL
        .db     37,29,0,0xA4  ; LDA UH
        .db     37,31,0,0x24  ; LDA UL
        .db     37,34,0,0x84  ; LDA XH
        .db     37,36,0,0x04  ; LDA XL
        .db     37,39,0,0x94  ; LDA YH
        .db     37,41,0,0x14  ; LDA YL
        .db     58,29,0,0xA0  ; SBC UH
        .db     58,31,0,0x20  ; SBC UL
        .db     58,34,0,0x80  ; SBC XH
        .db     58,36,0,0x00  ; SBC XL
        .db     58,39,0,0x90  ; SBC YH
        .db     58,41,0,0x10  ; SBC YL
        .db     70,29,0,0x28  ; STA UH
        .db     70,31,0,0x2A  ; STA UL
        .db     70,34,0,0x08  ; STA XH
        .db     70,36,0,0x0A  ; STA XL
        .db     70,39,0,0x18  ; STA YH
        .db     70,41,0,0x1A  ; STA YL
        .db     3,28,1,0xEA  ; ADR U
        .db     3,33,1,0xCA  ; ADR X
        .db     3,38,1,0xDA  ; ADR Y
        .db     28,23,0,0xDF  ; DEC A
        .db     28,28,0,0x66  ; DEC U
        .db     28,33,0,0x46  ; DEC X
        .db     28,38,0,0x56  ; DEC Y
        .db     34,23,0,0xDD  ; INC A
        .db     34,28,0,0x64  ; INC U
        .db     34,33,0,0x44  ; INC X
        .db     34,38,0,0x54  ; INC Y
        .db     38,28,0,0x67  ; LDE U
        .db     38,33,0,0x47  ; LDE X
        .db     38,38,0,0x57  ; LDE Y
        .db     40,25,1,0x58  ; LDX P
        .db     40,26,1,0x48  ; LDX S
        .db     40,28,1,0x28  ; LDX U
        .db     40,33,1,0x08  ; LDX X
        .db     40,38,1,0x18  ; LDX Y
        .db     41,28,0,0x65  ; LIN U
        .db     41,33,0,0x45  ; LIN X
        .db     41,38,0,0x55  ; LIN Y
        .db     47,23,1,0x8A  ; POP A
        .db     47,28,1,0x2A  ; POP U
        .db     47,33,1,0x0A  ; POP X
        .db     47,38,1,0x1A  ; POP Y
        .db     48,23,1,0xC8  ; PSH A
        .db     48,28,1,0xA8  ; PSH U
        .db     48,33,1,0x88  ; PSH X
        .db     48,38,1,0x98  ; PSH Y
        .db     60,28,0,0x63  ; SDE U
        .db     60,33,0,0x43  ; SDE X
        .db     60,38,0,0x53  ; SDE Y
        .db     66,28,0,0x61  ; SIN U
        .db     66,33,0,0x41  ; SIN X
        .db     66,38,0,0x51  ; SIN Y
        .db     71,25,1,0x5E  ; STX P
        .db     71,26,1,0x4E  ; STX S
        .db     71,28,1,0x6A  ; STX U
        .db     71,33,1,0x4A  ; STX X
        .db     71,38,1,0x5A  ; STX Y
        .db     4,0,0,0xF1  ; AEX 
        .db     5,0,1,0xCE  ; AM0 
        .db     6,0,1,0xDE  ; AM1 
        .db     9,0,1,0xCC  ; ATP 
        .db     10,0,1,0xEC  ; ATT 
        .db     22,0,1,0x8E  ; CDV 
        .db     23,0,0,0xF7  ; CIN 
        .db     33,0,1,0xB1  ; HLT 
        .db     35,0,1,0xBA  ; ITA 
        .db     43,0,0,0x38  ; NOP 
        .db     44,0,1,0x4C  ; OFF 
        .db     49,0,1,0xC0  ; RDP 
        .db     50,0,0,0xF9  ; REC 
        .db     51,0,1,0xBE  ; RIE 
        .db     52,0,0,0xDB  ; ROL 
        .db     53,0,0,0xD1  ; ROR 
        .db     54,0,0,0xE3  ; RPU 
        .db     55,0,0,0xB8  ; RPV 
        .db     56,0,0,0x8A  ; RTI 
        .db     57,0,0,0x9A  ; RTN 
        .db     61,0,1,0xC1  ; SDP 
        .db     62,0,0,0xFB  ; SEC 
        .db     63,0,0,0xD9  ; SHL 
        .db     64,0,0,0xD5  ; SHR 
        .db     65,0,1,0x81  ; SIE 
        .db     68,0,0,0xE1  ; SPU 
        .db     69,0,0,0xA8  ; SPV 
        .db     72,0,0,0xF5  ; TIN 
        .db     73,0,1,0xAA  ; TTA 
        .db     2,5,3,0x6F  ; ADI #(U),#$
        .db     2,7,3,0x4F  ; ADI #(X),#$
        .db     2,9,3,0x5F  ; ADI #(Y),#$
        .db     8,5,3,0x69  ; ANI #(U),#$
        .db     8,7,3,0x49  ; ANI #(X),#$
        .db     8,9,3,0x59  ; ANI #(Y),#$
        .db     16,5,3,0x6D  ; BII #(U),#$
        .db     16,7,3,0x4D  ; BII #(X),#$
        .db     16,9,3,0x5D  ; BII #(Y),#$
        .db     46,5,3,0x6B  ; ORI #(U),#$
        .db     46,7,3,0x4B  ; ORI #(X),#$
        .db     46,9,3,0x5B  ; ORI #(Y),#$
        .db     2,15,2,0x6F  ; ADI (U),#$
        .db     2,17,2,0x4F  ; ADI (X),#$
        .db     2,19,2,0x5F  ; ADI (Y),#$
        .db     2,3,3,0xEF  ; ADI #(@),#$
        .db     8,15,2,0x69  ; ANI (U),#$
        .db     8,17,2,0x49  ; ANI (X),#$
        .db     8,19,2,0x59  ; ANI (Y),#$
        .db     8,3,3,0xE9  ; ANI #(@),#$
        .db     16,15,2,0x6D  ; BII (U),#$
        .db     16,17,2,0x4D  ; BII (X),#$
        .db     16,19,2,0x5D  ; BII (Y),#$
        .db     16,3,3,0xED  ; BII #(@),#$
        .db     46,15,2,0x6B  ; ORI (U),#$
        .db     46,17,2,0x4B  ; ORI (X),#$
        .db     46,19,2,0x5B  ; ORI (Y),#$
        .db     46,3,3,0xEB  ; ORI #(@),#$
        .db     2,13,2,0xEF  ; ADI (@),#$
        .db     8,13,2,0xE9  ; ANI (@),#$
        .db     16,13,2,0xED  ; BII (@),#$
        .db     25,30,2,0x6C  ; CPI UH,#$
        .db     25,32,2,0x6E  ; CPI UL,#$
        .db     25,35,2,0x4C  ; CPI XH,#$
        .db     25,37,2,0x4E  ; CPI XL,#$
        .db     25,40,2,0x5C  ; CPI YH,#$
        .db     25,42,2,0x5E  ; CPI YL,#$
        .db     39,30,2,0x68  ; LDI UH,#$
        .db     39,32,2,0x6A  ; LDI UL,#$
        .db     39,35,2,0x48  ; LDI XH,#$
        .db     39,37,2,0x4A  ; LDI XL,#$
        .db     39,40,2,0x58  ; LDI YH,#$
        .db     39,42,2,0x5A  ; LDI YL,#$
        .db     46,13,2,0xEB  ; ORI (@),#$
        .db     1,2,3,0xA3  ; ADC #(@)
        .db     2,24,2,0xB3  ; ADI A,#$
        .db     7,2,3,0xA9  ; AND #(@)
        .db     8,24,2,0xB9  ; ANI A,#$
        .db     16,24,2,0xBF  ; BII A,#$
        .db     17,2,3,0xAF  ; BIT #(@)
        .db     24,2,3,0xA7  ; CPA #(@)
        .db     25,24,2,0xB7  ; CPI A,#$
        .db     32,2,3,0xAD  ; EOR #(@)
        .db     37,2,3,0xA5  ; LDA #(@)
        .db     39,24,2,0xB5  ; LDI A,#$
        .db     39,27,2,0xAA  ; LDI S,#@
        .db     45,2,3,0xAB  ; ORA #(@)
        .db     46,24,2,0xBB  ; ORI A,#$
        .db     58,2,3,0xA1  ; SBC #(@)
        .db     59,24,2,0xB1  ; SBI A,#$
        .db     70,2,3,0xAE  ; STA #(@)
        .db     1,12,2,0xA3  ; ADC (@)
        .db     7,12,2,0xA9  ; AND (@)
        .db     17,12,2,0xAF  ; BIT (@)
        .db     24,12,2,0xA7  ; CPA (@)
        .db     32,12,2,0xAD  ; EOR (@)
        .db     37,12,2,0xA5  ; LDA (@)
        .db     45,12,2,0xAB  ; ORA (@)
        .db     58,12,2,0xA1  ; SBC (@)
        .db     70,12,2,0xAE  ; STA (@)
        .db     1,1,2,0xB3  ; ADC #$
        .db     7,1,2,0xB9  ; AND #$
        .db     17,1,2,0xBF  ; BIT #$
        .db     24,1,2,0xB7  ; CPA #$
        .db     31,1,2,0xBD  ; EAI #$
        .db     32,1,2,0xBD  ; EOR #$
        .db     37,1,2,0xB5  ; LDA #$
        .db     45,1,2,0xBB  ; ORA #$
        .db     58,1,2,0xB1  ; SBC #$
        .db     11,20,2,0x9E  ; BCH <
        .db     11,21,2,0x8E  ; BCH >
        .db     12,20,2,0x91  ; BCR <
        .db     12,21,2,0x81  ; BCR >
        .db     13,20,2,0x93  ; BCS <
        .db     13,21,2,0x83  ; BCS >
        .db     14,20,2,0x95  ; BHR <
        .db     14,21,2,0x85  ; BHR >
        .db     15,20,2,0x97  ; BHS <
        .db     15,21,2,0x87  ; BHS >
        .db     18,20,2,0x9D  ; BVR <
        .db     18,21,2,0x8D  ; BVR >
        .db     19,20,2,0x9F  ; BVS <
        .db     19,21,2,0x8F  ; BVS >
        .db     20,20,2,0x99  ; BZR <
        .db     20,21,2,0x89  ; BZR >
        .db     21,20,2,0x9B  ; BZS <
        .db     21,21,2,0x8B  ; BZS >
        .db     36,22,2,0xBA  ; JMP @
        .db     42,10,2,0x88  ; LOP $
        .db     67,22,2,0xBE  ; SJP @
        .db     74,10,2,0xC1  ; VCR $
        .db     75,10,2,0xC3  ; VCS $
        .db     76,11,2,0x00  ; VEJ %
        .db     77,10,2,0xC5  ; VHR $
        .db     78,10,2,0xC7  ; VHS $
        .db     79,10,2,0xCD  ; VMJ $
        .db     80,10,2,0xCF  ; VVS $
        .db     81,10,2,0xC9  ; VZR $
        .db     82,10,2,0xCB  ; VZS $
as_end:
        .endif

dis_t0:
        .db     58,36  ; 00 SBC XL
        .db     58,16  ; 01 SBC (X)
        .db     1,36  ; 02 ADC XL
        .db     1,16  ; 03 ADC (X)
        .db     37,36  ; 04 LDA XL
        .db     37,16  ; 05 LDA (X)
        .db     24,36  ; 06 CPA XL
        .db     24,16  ; 07 CPA (X)
        .db     70,34  ; 08 STA XH
        .db     7,16  ; 09 AND (X)
        .db     70,36  ; 0A STA XL
        .db     45,16  ; 0B ORA (X)
        .db     27,16  ; 0C DCS (X)
        .db     32,16  ; 0D EOR (X)
        .db     70,16  ; 0E STA (X)
        .db     17,16  ; 0F BIT (X)
        .db     58,41  ; 10 SBC YL
        .db     58,18  ; 11 SBC (Y)
        .db     1,41  ; 12 ADC YL
        .db     1,18  ; 13 ADC (Y)
        .db     37,41  ; 14 LDA YL
        .db     37,18  ; 15 LDA (Y)
        .db     24,41  ; 16 CPA YL
        .db     24,18  ; 17 CPA (Y)
        .db     70,39  ; 18 STA YH
        .db     7,18  ; 19 AND (Y)
        .db     70,41  ; 1A STA YL
        .db     45,18  ; 1B ORA (Y)
        .db     27,18  ; 1C DCS (Y)
        .db     32,18  ; 1D EOR (Y)
        .db     70,18  ; 1E STA (Y)
        .db     17,18  ; 1F BIT (Y)
        .db     58,31  ; 20 SBC UL
        .db     58,14  ; 21 SBC (U)
        .db     1,31  ; 22 ADC UL
        .db     1,14  ; 23 ADC (U)
        .db     37,31  ; 24 LDA UL
        .db     37,14  ; 25 LDA (U)
        .db     24,31  ; 26 CPA UL
        .db     24,14  ; 27 CPA (U)
        .db     70,29  ; 28 STA UH
        .db     7,14  ; 29 AND (U)
        .db     70,31  ; 2A STA UL
        .db     45,14  ; 2B ORA (U)
        .db     27,14  ; 2C DCS (U)
        .db     32,14  ; 2D EOR (U)
        .db     70,14  ; 2E STA (U)
        .db     17,14  ; 2F BIT (U)
        .db     0,0  ; 30
        .db     0,0  ; 31
        .db     0,0  ; 32
        .db     0,0  ; 33
        .db     0,0  ; 34
        .db     0,0  ; 35
        .db     0,0  ; 36
        .db     0,0  ; 37
        .db     43,0  ; 38 NOP 
        .db     0,0  ; 39
        .db     0,0  ; 3A
        .db     0,0  ; 3B
        .db     0,0  ; 3C
        .db     0,0  ; 3D
        .db     0,0  ; 3E
        .db     0,0  ; 3F
        .db     34,36  ; 40 INC XL
        .db     66,33  ; 41 SIN X
        .db     28,36  ; 42 DEC XL
        .db     60,33  ; 43 SDE X
        .db     34,33  ; 44 INC X
        .db     41,33  ; 45 LIN X
        .db     28,33  ; 46 DEC X
        .db     38,33  ; 47 LDE X
        .db     39,35  ; 48 LDI XH,#$
        .db     8,17  ; 49 ANI (X),#$
        .db     39,37  ; 4A LDI XL,#$
        .db     46,17  ; 4B ORI (X),#$
        .db     25,35  ; 4C CPI XH,#$
        .db     16,17  ; 4D BII (X),#$
        .db     25,37  ; 4E CPI XL,#$
        .db     2,17  ; 4F ADI (X),#$
        .db     34,41  ; 50 INC YL
        .db     66,38  ; 51 SIN Y
        .db     28,41  ; 52 DEC YL
        .db     60,38  ; 53 SDE Y
        .db     34,38  ; 54 INC Y
        .db     41,38  ; 55 LIN Y
        .db     28,38  ; 56 DEC Y
        .db     38,38  ; 57 LDE Y
        .db     39,40  ; 58 LDI YH,#$
        .db     8,19  ; 59 ANI (Y),#$
        .db     39,42  ; 5A LDI YL,#$
        .db     46,19  ; 5B ORI (Y),#$
        .db     25,40  ; 5C CPI YH,#$
        .db     16,19  ; 5D BII (Y),#$
        .db     25,42  ; 5E CPI YL,#$
        .db     2,19  ; 5F ADI (Y),#$
        .db     34,31  ; 60 INC UL
        .db     66,28  ; 61 SIN U
        .db     28,31  ; 62 DEC UL
        .db     60,28  ; 63 SDE U
        .db     34,28  ; 64 INC U
        .db     41,28  ; 65 LIN U
        .db     28,28  ; 66 DEC U
        .db     38,28  ; 67 LDE U
        .db     39,30  ; 68 LDI UH,#$
        .db     8,15  ; 69 ANI (U),#$
        .db     39,32  ; 6A LDI UL,#$
        .db     46,15  ; 6B ORI (U),#$
        .db     25,30  ; 6C CPI UH,#$
        .db     16,15  ; 6D BII (U),#$
        .db     25,32  ; 6E CPI UL,#$
        .db     2,15  ; 6F ADI (U),#$
        .db     0,0  ; 70
        .db     0,0  ; 71
        .db     0,0  ; 72
        .db     0,0  ; 73
        .db     0,0  ; 74
        .db     0,0  ; 75
        .db     0,0  ; 76
        .db     0,0  ; 77
        .db     0,0  ; 78
        .db     0,0  ; 79
        .db     0,0  ; 7A
        .db     0,0  ; 7B
        .db     0,0  ; 7C
        .db     0,0  ; 7D
        .db     0,0  ; 7E
        .db     0,0  ; 7F
        .db     58,34  ; 80 SBC XH
        .db     12,21  ; 81 BCR >
        .db     1,34  ; 82 ADC XH
        .db     13,21  ; 83 BCS >
        .db     37,34  ; 84 LDA XH
        .db     14,21  ; 85 BHR >
        .db     24,34  ; 86 CPA XH
        .db     15,21  ; 87 BHS >
        .db     42,20  ; 88 LOP <
        .db     20,21  ; 89 BZR >
        .db     56,0  ; 8A RTI 
        .db     21,21  ; 8B BZS >
        .db     26,16  ; 8C DCA (X)
        .db     18,21  ; 8D BVR >
        .db     11,21  ; 8E BCH >
        .db     19,21  ; 8F BVS >
        .db     58,39  ; 90 SBC YH
        .db     12,20  ; 91 BCR <
        .db     1,39  ; 92 ADC YH
        .db     13,20  ; 93 BCS <
        .db     37,39  ; 94 LDA YH
        .db     14,20  ; 95 BHR <
        .db     24,39  ; 96 CPA YH
        .db     15,20  ; 97 BHS <
        .db     0,0  ; 98
        .db     20,20  ; 99 BZR <
        .db     57,0  ; 9A RTN 
        .db     21,20  ; 9B BZS <
        .db     26,18  ; 9C DCA (Y)
        .db     18,20  ; 9D BVR <
        .db     11,20  ; 9E BCH <
        .db     19,20  ; 9F BVS <
        .db     58,29  ; A0 SBC UH
        .db     58,12  ; A1 SBC (@)
        .db     1,29  ; A2 ADC UH
        .db     1,12  ; A3 ADC (@)
        .db     37,29  ; A4 LDA UH
        .db     37,12  ; A5 LDA (@)
        .db     24,29  ; A6 CPA UH
        .db     24,12  ; A7 CPA (@)
        .db     69,0  ; A8 SPV 
        .db     7,12  ; A9 AND (@)
        .db     39,27  ; AA LDI S,#@
        .db     45,12  ; AB ORA (@)
        .db     26,14  ; AC DCA (U)
        .db     32,12  ; AD EOR (@)
        .db     70,12  ; AE STA (@)
        .db     17,12  ; AF BIT (@)
        .db     0,0  ; B0
        .db     59,24  ; B1 SBI A,#$
        .db     0,0  ; B2
        .db     2,24  ; B3 ADI A,#$
        .db     0,0  ; B4
        .db     39,24  ; B5 LDI A,#$
        .db     0,0  ; B6
        .db     25,24  ; B7 CPI A,#$
        .db     55,0  ; B8 RPV 
        .db     8,24  ; B9 ANI A,#$
        .db     36,22  ; BA JMP @
        .db     46,24  ; BB ORI A,#$
        .db     0,0  ; BC
        .db     31,1  ; BD EAI #$
        .db     67,22  ; BE SJP @
        .db     16,24  ; BF BII A,#$
        .db     76,11  ; C0 VEJ %
        .db     74,10  ; C1 VCR $
        .db     76,11  ; C2 VEJ %
        .db     75,10  ; C3 VCS $
        .db     76,11  ; C4 VEJ %
        .db     77,10  ; C5 VHR $
        .db     76,11  ; C6 VEJ %
        .db     78,10  ; C7 VHS $
        .db     76,11  ; C8 VEJ %
        .db     81,10  ; C9 VZR $
        .db     76,11  ; CA VEJ %
        .db     82,10  ; CB VZS $
        .db     76,11  ; CC VEJ %
        .db     79,10  ; CD VMJ $
        .db     76,11  ; CE VEJ %
        .db     80,10  ; CF VVS $
        .db     76,11  ; D0 VEJ %
        .db     53,0  ; D1 ROR 
        .db     76,11  ; D2 VEJ %
        .db     30,16  ; D3 DRR (X)
        .db     76,11  ; D4 VEJ %
        .db     64,0  ; D5 SHR 
        .db     76,11  ; D6 VEJ %
        .db     29,16  ; D7 DRL (X)
        .db     76,11  ; D8 VEJ %
        .db     63,0  ; D9 SHL 
        .db     76,11  ; DA VEJ %
        .db     52,0  ; DB ROL 
        .db     76,11  ; DC VEJ %
        .db     34,23  ; DD INC A
        .db     76,11  ; DE VEJ %
        .db     28,23  ; DF DEC A
        .db     76,11  ; E0 VEJ %
        .db     68,0  ; E1 SPU 
        .db     76,11  ; E2 VEJ %
        .db     54,0  ; E3 RPU 
        .db     76,11  ; E4 VEJ %
        .db     0,0  ; E5
        .db     76,11  ; E6 VEJ %
        .db     0,0  ; E7
        .db     76,11  ; E8 VEJ %
        .db     8,13  ; E9 ANI (@),#$
        .db     76,11  ; EA VEJ %
        .db     46,13  ; EB ORI (@),#$
        .db     76,11  ; EC VEJ %
        .db     16,13  ; ED BII (@),#$
        .db     76,11  ; EE VEJ %
        .db     2,13  ; EF ADI (@),#$
        .db     76,11  ; F0 VEJ %
        .db     4,0  ; F1 AEX 
        .db     76,11  ; F2 VEJ %
        .db     0,0  ; F3
        .db     76,11  ; F4 VEJ %
        .db     72,0  ; F5 TIN 
        .db     76,11  ; F6 VEJ %
        .db     23,0  ; F7 CIN 
        .db     0,0  ; F8
        .db     50,0  ; F9 REC 
        .db     0,0  ; FA
        .db     62,0  ; FB SEC 
        .db     0,0  ; FC
        .db     0,0  ; FD
        .db     0,0  ; FE
        .db     0,0  ; FF

dis_fd:
        .db     0,0  ; 00
        .db     58,6  ; 01 SBC #(X)
        .db     0,0  ; 02
        .db     1,6  ; 03 ADC #(X)
        .db     0,0  ; 04
        .db     37,6  ; 05 LDA #(X)
        .db     0,0  ; 06
        .db     24,6  ; 07 CPA #(X)
        .db     40,33  ; 08 LDX X
        .db     7,6  ; 09 AND #(X)
        .db     47,33  ; 0A POP X
        .db     45,6  ; 0B ORA #(X)
        .db     27,6  ; 0C DCS #(X)
        .db     32,6  ; 0D EOR #(X)
        .db     70,6  ; 0E STA #(X)
        .db     17,6  ; 0F BIT #(X)
        .db     0,0  ; 10
        .db     58,8  ; 11 SBC #(Y)
        .db     0,0  ; 12
        .db     1,8  ; 13 ADC #(Y)
        .db     0,0  ; 14
        .db     37,8  ; 15 LDA #(Y)
        .db     0,0  ; 16
        .db     24,8  ; 17 CPA #(Y)
        .db     40,38  ; 18 LDX Y
        .db     7,8  ; 19 AND #(Y)
        .db     47,38  ; 1A POP Y
        .db     45,8  ; 1B ORA #(Y)
        .db     27,8  ; 1C DCS #(Y)
        .db     32,8  ; 1D EOR #(Y)
        .db     70,8  ; 1E STA #(Y)
        .db     17,8  ; 1F BIT #(Y)
        .db     0,0  ; 20
        .db     58,4  ; 21 SBC #(U)
        .db     0,0  ; 22
        .db     1,4  ; 23 ADC #(U)
        .db     0,0  ; 24
        .db     37,4  ; 25 LDA #(U)
        .db     0,0  ; 26
        .db     24,4  ; 27 CPA #(U)
        .db     40,28  ; 28 LDX U
        .db     7,4  ; 29 AND #(U)
        .db     47,28  ; 2A POP U
        .db     45,4  ; 2B ORA #(U)
        .db     27,4  ; 2C DCS #(U)
        .db     32,4  ; 2D EOR #(U)
        .db     70,4  ; 2E STA #(U)
        .db     17,4  ; 2F BIT #(U)
        .db     0,0  ; 30
        .db     0,0  ; 31
        .db     0,0  ; 32
        .db     0,0  ; 33
        .db     0,0  ; 34
        .db     0,0  ; 35
        .db     0,0  ; 36
        .db     0,0  ; 37
        .db     0,0  ; 38
        .db     0,0  ; 39
        .db     0,0  ; 3A
        .db     0,0  ; 3B
        .db     0,0  ; 3C
        .db     0,0  ; 3D
        .db     0,0  ; 3E
        .db     0,0  ; 3F
        .db     34,34  ; 40 INC XH
        .db     0,0  ; 41
        .db     28,34  ; 42 DEC XH
        .db     0,0  ; 43
        .db     0,0  ; 44
        .db     0,0  ; 45
        .db     0,0  ; 46
        .db     0,0  ; 47
        .db     40,26  ; 48 LDX S
        .db     8,7  ; 49 ANI #(X),#$
        .db     71,33  ; 4A STX X
        .db     46,7  ; 4B ORI #(X),#$
        .db     44,0  ; 4C OFF 
        .db     16,7  ; 4D BII #(X),#$
        .db     71,26  ; 4E STX S
        .db     2,7  ; 4F ADI #(X),#$
        .db     34,39  ; 50 INC YH
        .db     0,0  ; 51
        .db     28,39  ; 52 DEC YH
        .db     0,0  ; 53
        .db     0,0  ; 54
        .db     0,0  ; 55
        .db     0,0  ; 56
        .db     0,0  ; 57
        .db     40,25  ; 58 LDX P
        .db     8,9  ; 59 ANI #(Y),#$
        .db     71,38  ; 5A STX Y
        .db     46,9  ; 5B ORI #(Y),#$
        .db     0,0  ; 5C
        .db     16,9  ; 5D BII #(Y),#$
        .db     71,25  ; 5E STX P
        .db     2,9  ; 5F ADI #(Y),#$
        .db     34,29  ; 60 INC UH
        .db     0,0  ; 61
        .db     28,29  ; 62 DEC UH
        .db     0,0  ; 63
        .db     0,0  ; 64
        .db     0,0  ; 65
        .db     0,0  ; 66
        .db     0,0  ; 67
        .db     0,0  ; 68
        .db     8,5  ; 69 ANI #(U),#$
        .db     71,28  ; 6A STX U
        .db     46,5  ; 6B ORI #(U),#$
        .db     0,0  ; 6C
        .db     16,5  ; 6D BII #(U),#$
        .db     0,0  ; 6E
        .db     2,5  ; 6F ADI #(U),#$
        .db     0,0  ; 70
        .db     0,0  ; 71
        .db     0,0  ; 72
        .db     0,0  ; 73
        .db     0,0  ; 74
        .db     0,0  ; 75
        .db     0,0  ; 76
        .db     0,0  ; 77
        .db     0,0  ; 78
        .db     0,0  ; 79
        .db     0,0  ; 7A
        .db     0,0  ; 7B
        .db     0,0  ; 7C
        .db     0,0  ; 7D
        .db     0,0  ; 7E
        .db     0,0  ; 7F
        .db     0,0  ; 80
        .db     65,0  ; 81 SIE 
        .db     0,0  ; 82
        .db     0,0  ; 83
        .db     0,0  ; 84
        .db     0,0  ; 85
        .db     0,0  ; 86
        .db     0,0  ; 87
        .db     48,33  ; 88 PSH X
        .db     0,0  ; 89
        .db     47,23  ; 8A POP A
        .db     0,0  ; 8B
        .db     26,6  ; 8C DCA #(X)
        .db     0,0  ; 8D
        .db     22,0  ; 8E CDV 
        .db     0,0  ; 8F
        .db     0,0  ; 90
        .db     0,0  ; 91
        .db     0,0  ; 92
        .db     0,0  ; 93
        .db     0,0  ; 94
        .db     0,0  ; 95
        .db     0,0  ; 96
        .db     0,0  ; 97
        .db     48,38  ; 98 PSH Y
        .db     0,0  ; 99
        .db     0,0  ; 9A
        .db     0,0  ; 9B
        .db     26,8  ; 9C DCA #(Y)
        .db     0,0  ; 9D
        .db     0,0  ; 9E
        .db     0,0  ; 9F
        .db     0,0  ; A0
        .db     58,2  ; A1 SBC #(@)
        .db     0,0  ; A2
        .db     1,2  ; A3 ADC #(@)
        .db     0,0  ; A4
        .db     37,2  ; A5 LDA #(@)
        .db     0,0  ; A6
        .db     24,2  ; A7 CPA #(@)
        .db     48,28  ; A8 PSH U
        .db     7,2  ; A9 AND #(@)
        .db     73,0  ; AA TTA 
        .db     45,2  ; AB ORA #(@)
        .db     26,4  ; AC DCA #(U)
        .db     32,2  ; AD EOR #(@)
        .db     70,2  ; AE STA #(@)
        .db     17,2  ; AF BIT #(@)
        .db     0,0  ; B0
        .db     33,0  ; B1 HLT 
        .db     0,0  ; B2
        .db     0,0  ; B3
        .db     0,0  ; B4
        .db     0,0  ; B5
        .db     0,0  ; B6
        .db     0,0  ; B7
        .db     0,0  ; B8
        .db     0,0  ; B9
        .db     35,0  ; BA ITA 
        .db     0,0  ; BB
        .db     0,0  ; BC
        .db     0,0  ; BD
        .db     51,0  ; BE RIE 
        .db     0,0  ; BF
        .db     49,0  ; C0 RDP 
        .db     61,0  ; C1 SDP 
        .db     0,0  ; C2
        .db     0,0  ; C3
        .db     0,0  ; C4
        .db     0,0  ; C5
        .db     0,0  ; C6
        .db     0,0  ; C7
        .db     48,23  ; C8 PSH A
        .db     0,0  ; C9
        .db     3,33  ; CA ADR X
        .db     0,0  ; CB
        .db     9,0  ; CC ATP 
        .db     0,0  ; CD
        .db     5,0  ; CE AM0 
        .db     0,0  ; CF
        .db     0,0  ; D0
        .db     0,0  ; D1
        .db     0,0  ; D2
        .db     30,6  ; D3 DRR #(X)
        .db     0,0  ; D4
        .db     0,0  ; D5
        .db     0,0  ; D6
        .db     29,6  ; D7 DRL #(X)
        .db     0,0  ; D8
        .db     0,0  ; D9
        .db     3,38  ; DA ADR Y
        .db     0,0  ; DB
        .db     0,0  ; DC
        .db     0,0  ; DD
        .db     6,0  ; DE AM1 
        .db     0,0  ; DF
        .db     0,0  ; E0
        .db     0,0  ; E1
        .db     0,0  ; E2
        .db     0,0  ; E3
        .db     0,0  ; E4
        .db     0,0  ; E5
        .db     0,0  ; E6
        .db     0,0  ; E7
        .db     0,0  ; E8
        .db     8,3  ; E9 ANI #(@),#$
        .db     3,28  ; EA ADR U
        .db     46,3  ; EB ORI #(@),#$
        .db     10,0  ; EC ATT 
        .db     16,3  ; ED BII #(@),#$
        .db     0,0  ; EE
        .db     2,3  ; EF ADI #(@),#$
        .db     0,0  ; F0
        .db     0,0  ; F1
        .db     0,0  ; F2
        .db     0,0  ; F3
        .db     0,0  ; F4
        .db     0,0  ; F5
        .db     0,0  ; F6
        .db     0,0  ; F7
        .db     0,0  ; F8
        .db     0,0  ; F9
        .db     0,0  ; FA
        .db     0,0  ; FB
        .db     0,0  ; FC
        .db     0,0  ; FD
        .db     0,0  ; FE
        .db     0,0  ; FF
