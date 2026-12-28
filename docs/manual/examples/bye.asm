; BYE.ASM: stop the emulator from CP/M, with exit code 0.
EXIT    EQU     0F0FFH          ; EMU_EXIT, in ME1

        ORG     100H
start:  LDI     A,#0
        STA     #(EXIT)
        END
