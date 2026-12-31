10 REM DOCK SHIFT - standalone edition with packed assets
20 soundReady%=0:soundMapped%=0:playing%=0:savedError%=0
30 ON ERROR GOTO 300
40 DIM pixels% 255,copy% 63,history% 511,floor% 95
50 DIM cargo%(3),start%(3),nibble%(15),best%(2)
55 DIM decodeState% 6,font% 31,markers% 95,decoder% 223
60 IF pixels%<&8000 OR copy%<&8000 THEN reason$="VIDEO BUFFERS MUST BE ABOVE &8000":GOTO 320
70 PROCassemble:PROCdecoder
75 PROCallocate
80 push%=FNloadEffect(7,"push.zsf"):dock%=FNloadEffect(8,"dock.zsf")
90 MODE 10:PRINT TAB(3,7);"loading dock";
100 PROCtiles:PROCpalette
110 PROCfont:CLS
120 PROCsoundOpen
130 room%=1:PROCloadRoom
140 REPEAT
150 PROCtickSound
160 key%=INKEY(0)
170 IF key%>=97 AND key%<=122 THEN key%=key%-32
180 IF key%=82 THEN PROCresetRoom
190 IF key%=85 THEN PROCundo
200 IF (key%=10 OR key%=13) AND cleared% THEN room%=3-room%:PROCloadRoom:key%=0
210 IF NOT cleared% THEN PROCdirection(key%)
220 UNTIL key%=81
230 PROCsoundClose:MODE 3
240 END
300 savedError%=ERR:savedLine%=ERL
305 ON ERROR OFF
320 REM Restore hardware on any load error
325 IF soundMapped% THEN PROCsoundUnmap
330 IF soundReady% THEN PROCsoundClose
340 MODE 3
345 IF savedError%=17 THEN END
350 IF savedError% THEN REPORT:PRINT " at line ";savedLine% ELSE PRINT reason$
360 END
1000 DEF PROCassemble
1010 REM Copy HL to DE for BC bytes, with A selecting the physical VRAM page.
1020 REM &4000 is the mapped window. Code, data and stack stay outside it.
1025 REM LD A,I samples IFF2 on the CMOS Z80 used by Zeal.
1030 P%=copy%
1040 [
1050 PUSH AF
1060 LD A,I
1070 DI
1072 EX AF,AF'
1074 POP AF
1076 EX AF,AF'
1080 PUSH AF
1090 LD A,&40
1100 IN A,(&F0)
1110 PUSH AF
1120 EX AF,AF'
1130 OUT (&F1),A
1140 LDIR
1150 POP AF
1160 OUT (&F1),A
1170 POP AF
1230 RET PO
1240 EI
1250 RET
1260 ]
1270 ENDPROC
1300 DEF PROCvram(page%,offset%,length%)
1310 REM BBC CALL takes the low bytes of A%, B%, C%, D%, E%, H%, L%.
1320 A%=page%:B%=length% DIV 256:C%=length% MOD 256
1330 D%=&40+offset% DIV 256:E%=offset% MOD 256
1340 H%=pixels% DIV 256:L%=pixels% MOD 256
1350 CALL copy%
1360 ENDPROC
1400 DEF PROCasset(id%,size%)
1410 LOCAL packed%,offset%,take%,target%
1420 reason$="BAD PACKED ASSET "+STR$(id%):PROCheader(id%)
1430 IF size%>=0 AND assetSize%<>size% THEN GOTO 320
1440 packed%=packedSize%:decodeState%?6=0
1450 FOR offset%=0 TO packed%-1 STEP 48
1460 take%=packed%-offset%:IF take%>48 THEN take%=48
1470 READ chunk$
1480 IF LEN(chunk$)<>4*((take%+2) DIV 3) THEN GOTO 320
1490 target%=encoded%+offset%:D%=target% DIV 256:E%=target% MOD 256
1492 B%=LEN(chunk$) DIV 4:CALL decoder%,chunk$
1494 IF decodeState%?6 THEN GOTO 320
1496 NEXT
1498 decodeState%!0=encoded%:decodeState%!2=encoded%+packed%:assetLeft%=assetSize%
1499 ENDPROC
1500 DEF PROCclose
1510 IF assetLeft%<>0 OR decodeState%?4<>0 THEN GOTO 320
1515 IF (decodeState%!0 AND &FFFF)<>(decodeState%!2 AND &FFFF) THEN GOTO 320
1520 ENDPROC
1600 DEF PROCtiles
1610 LOCAL tile%
1620 PROCasset(0,8*256)
1650 FOR tile%=0 TO 7
1660 PROCreadPixels(256)
1680 PROCvram(&44,tile%*256,256)
1690 NEXT
1700 PROCclose
1710 ENDPROC
1720 DEF PROCreadPixels(count%)
1730 PROCtransfer(pixels%,count%)
1745 ENDPROC
1750 DEF PROCpalette
1760 LOCAL offset%,size%,chunk%
1770 PROCasset(1,-1):size%=assetSize%
1775 IF size%<32 OR size%>512 OR size% MOD 2<>0 THEN reason$="BAD RGB565 PALETTE: dock.ztp":GOTO 320
1780 FOR offset%=0 TO size%-1 STEP 256
1785 chunk%=size%-offset%:IF chunk%>256 THEN chunk%=256
1790 PROCreadPixels(chunk%)
1800 PROCvram(&40,&E00+offset%,chunk%)
1805 NEXT:PROCclose
1810 ENDPROC
1820 DEF PROCfont
1822 REM Expand each four-bit mask to four 8bpp pixels, ink 7 over ink 0.
1824 LOCAL glyph%,i%,value%,bit%,weight%,mask%,tile%,size%,skip%
1826 FOR mask%=0 TO 15
1828 weight%=1
1829 bit%=8
1830 REPEAT
1832 IF (mask% AND bit%)<>0 THEN nibble%(mask%)=nibble%(mask%)+7*weight%
1834 bit%=bit% DIV 2
1835 IF bit%<>0 THEN weight%=weight%*256
1836 UNTIL bit%=0:NEXT
1837 PROCasset(2,-1):size%=assetSize%
1838 IF size%<91*32 OR size%>512*32 OR size% MOD 32<>0 THEN reason$="CHECK 1BPP FONT: stencil.zts":GOTO 320
1839 FOR skip%=1 TO 4:PROCtransfer(pixels%,256):NEXT
1840 FOR glyph%=32 TO 90
1841 PROCtransfer(font%,32)
1842 FOR i%=0 TO 248 STEP 8
1844 value%=font%?(i% DIV 8)
1846 pixels%!i%=nibble%(value% DIV 16):pixels%!(i%+4)=nibble%(value% MOD 16)
1848 NEXT
1850 tile%=128+glyph%
1852 PROCvram(&44+tile% DIV 64,(tile% MOD 64)*256,256)
1854 NEXT
1856 ENDPROC
1900 DEF PROCloadRoom
1910 LOCAL i%,row%,col%,tile%,robots%,pads%,suffix$
1915 IF playing% THEN PROCvoice(0,0,&80):playing%=0
1920 suffix$=STR$(room%)+".ztm"
1930 PROCasset(2*room%+1,96):pads%=0
1935 PROCtransfer(floor%,96)
1940 FOR i%=0 TO 95
1950 tile%=floor%?i%
1960 IF tile%<1 OR tile%>3 THEN PROCmapError("bg"+suffix$,i%,"USE FLOOR IDS 1 TO 3")
1970 IF tile%=3 THEN pads%=pads%+1
1980 NEXT:PROCclose
1990 PROCasset(2*room%+2,96):PROCtransfer(markers%,96):robots%=0:boxes%=0
2000 FOR row%=0 TO 7
2010 FOR col%=0 TO 11
2020 i%=12*row%+col%:tile%=markers%?i%
2030 IF tile%<>4 AND tile%<>5 AND tile%<>7 AND tile%<>255 THEN PROCmapError("fg"+suffix$,i%,"USE IDS 4, 5, 7 OR EMPTY MARKER 255")
2040 IF (tile%=4 OR tile%=5) AND floor%?i%=2 THEN PROCmapError("fg"+suffix$,i%,"MOVE SPRITE OFF THE WALL")
2050 IF tile%=4 THEN origin%=i%:robots%=robots%+1
2060 IF tile%=5 THEN PROCaddCargo(i%)
2070 IF tile%=7 THEN pixels%?col%=7 ELSE pixels%?col%=0
2080 NEXT
2090 PROCvram(&40,&1000+80*(3+row%)+4,12)
2100 FOR col%=0 TO 11:pixels%?col%=floor%?(row%*12+col%):NEXT
2110 PROCvram(&40,80*(3+row%)+4,12)
2120 NEXT:PROCclose
2130 IF robots%<>1 OR boxes%=0 OR boxes%<>pads% THEN GOTO 2160
2140 PROChud:PROCresetRoom
2150 ENDPROC
2160 reason$="ROOM "+STR$(room%)+": "+STR$(robots%)+" ROBOTS, "+STR$(boxes%)+" CRATES, "+STR$(pads%)+" PADS"
2170 GOTO 320
2180 DEF PROCmapError(map$,cell%,message$)
2185 reason$=map$+" COL "+STR$(cell% MOD 12)+" ROW "+STR$(cell% DIV 12)+": "+message$
2190 GOTO 320
2200 DEF PROCaddCargo(cell%)
2210 IF boxes%=3 THEN reason$="AT MOST THREE CRATES PER ROOM":GOTO 320
2220 boxes%=boxes%+1:start%(boxes%)=cell%
2230 ENDPROC
2300 DEF PROCresetRoom
2310 LOCAL i%
2320 player%=origin%:moves%=0:undos%=0
2330 FOR i%=1 TO boxes%:cargo%(i%)=start%(i%):NEXT
2340 PROCdraw
2350 ENDPROC
2400 DEF PROCdirection(keycode%)
2410 IF keycode%=87 THEN PROCmove(0,-1)
2420 IF keycode%=65 THEN PROCmove(-1,0)
2430 IF keycode%=83 THEN PROCmove(0,1)
2440 IF keycode%=68 THEN PROCmove(1,0)
2450 ENDPROC
2500 DEF FNstep(cell%,dx%,dy%)
2510 LOCAL x%,y%,next%
2520 x%=cell% MOD 12+dx%:y%=cell% DIV 12+dy%
2530 IF x%<0 OR x%>=12 OR y%<0 OR y%>=8 THEN =-1
2540 next%=y%*12+x%
2550 IF floor%?next%=2 THEN =-1
2560 =next%
2600 DEF FNcrate(cell%)
2610 LOCAL i%,found%
2620 FOR i%=1 TO boxes%
2630 IF cargo%(i%)=cell% THEN found%=i%
2640 NEXT
2650 =found%
2700 DEF PROCmove(dx%,dy%)
2710 LOCAL next%,crate%,beyond%,slot%
2720 next%=FNstep(player%,dx%,dy%)
2730 IF next%<0 THEN ENDPROC
2740 crate%=FNcrate(next%)
2750 IF crate%=0 THEN GOTO 2810
2760 beyond%=FNstep(next%,dx%,dy%)
2770 IF beyond%<0 THEN ENDPROC
2780 IF FNcrate(beyond%)<>0 THEN ENDPROC
2790 cargo%(crate%)=beyond%
2810 slot%=2*(moves% MOD 256):history%?slot%=player%:history%?(slot%+1)=crate%
2815 IF undos%<256 THEN undos%=undos%+1
2820 player%=next%:moves%=moves%+1
2830 PROCdraw
2832 IF crate%=0 THEN ENDPROC
2835 IF floor%?beyond%=3 THEN PROCplay(dock%) ELSE PROCplay(push%)
2840 ENDPROC
2900 DEF PROCundo
2905 LOCAL slot%,crate%
2910 IF undos%=0 THEN ENDPROC
2920 moves%=moves%-1:undos%=undos%-1
2925 slot%=2*(moves% MOD 256):crate%=history%?(slot%+1)
2930 IF crate%<>0 THEN cargo%(crate%)=player%
2935 player%=history%?slot%
2940 PROCdraw
2950 ENDPROC
2960 DEF PROChud
2970 PRINT TAB(5,0);"DOCK SHIFT";
2975 PRINT TAB(1,2);"ROOM ";STR$(room%);"/2";
2980 PRINT TAB(1,13);"WASD MOVE  U UNDO";
2985 PRINT TAB(1,14);"R RESET    Q QUIT";
2990 ENDPROC
3000 DEF PROCdraw
3010 LOCAL i%,tile%,loaded%
3020 loaded%=0
3030 PROCsprite(0,player%,4)
3040 FOR i%=1 TO boxes%
3050 tile%=5
3060 IF floor%?(cargo%(i%))=3 THEN tile%=6:loaded%=loaded%+1
3070 PROCsprite(i%,cargo%(i%),tile%)
3080 NEXT
3090 IF boxes%<3 THEN FOR i%=boxes%+1 TO 3:PROCsprite(i%,-1,0):NEXT
3110 cleared%=(loaded%=boxes%)
3120 IF cleared% AND (best%(room%)=0 OR moves%<best%(room%)) THEN best%(room%)=moves%
3130 PRINT TAB(11,2);"PADS ";STR$(loaded%);"/";STR$(boxes%);
3140 PRINT TAB(1,11);"MOVES ";FNscore(moves%);
3150 IF best%(room%)>0 THEN PRINT TAB(11,11);"BEST ";FNscore(best%(room%)); ELSE PRINT TAB(11,11);"         ";
3170 IF NOT cleared% THEN PRINT TAB(1,12);"PUSH TO TEAL PADS ";:ENDPROC
3180 IF room%=1 THEN PRINT TAB(1,12);"CLEAR  ENTER NEXT "; ELSE PRINT TAB(1,12);"DONE  ENTER REPLAY";
3190 ENDPROC
3200 DEF PROCsprite(id%,cell%,tile%)
3210 LOCAL x%,y%
3220 x%=0:y%=0
3230 IF cell%>=0 THEN x%=16*(5+cell% MOD 12):y%=16*(4+cell% DIV 12)
3240 pixels%?0=y% MOD 256:pixels%?1=y% DIV 256
3250 pixels%?2=x% MOD 256:pixels%?3=x% DIV 256
3260 pixels%?4=tile%:pixels%?5=0:pixels%?6=0:pixels%?7=0
3270 PROCvram(&40,&2800+8*id%,8)
3280 ENDPROC
3300 DEF FNscore(number%)
3310 IF number%>999 THEN ="999+"
3320 =LEFT$(STR$(number%)+"    ",4)
3400 DEF FNloadEffect(id%,name$)
3410 LOCAL n%,pos%,effect%
3420 PROCasset(id%,-1)
3430 n%=assetSize%:reason$="BAD ZSF: "+name$
3440 IF n%<11 OR n%>389 THEN GOTO 320
3450 DIM effect% n%-1:PROCtransfer(effect%,n%)
3460 PROCclose
3470 IF effect%?0<>90 OR effect%?1<>83 OR effect%?2<>70 OR effect%?3<>1 THEN GOTO 320
3480 IF 5+6*(effect%?4)<>n% THEN GOTO 320
3490 FOR pos%=5 TO n%-1 STEP 6
3500 IF effect%?pos%>3 OR effect%?(pos%+1)=0 THEN GOTO 320
3510 IF FNword(effect%+pos%+2)>22045 OR FNword(effect%+pos%+4)>22045 THEN GOTO 320
3520 NEXT
3530 =effect%
3550 DEF FNword(addr%)=addr%?0+256*(addr%?1)
3600 DEF PROCsoundOpen
3620 PROCsoundMap
3630 left%=GET(&AB):right%=GET(&AC):hold%=GET(&AD)
3640 volume%=GET(&AE):select%=GET(&AF):soundReady%=1
3650 PUT &AF,8:PUT &A3,&80
3660 PUT &AB,left% OR 8:PUT &AC,right% OR 8
3670 PUT &AD,hold% AND &F7:PUT &AE,&05
3680 PUT &AF,select%:PROCsoundUnmap
3700 ENDPROC
3750 DEF PROCsoundClose
3770 PROCsoundMap:PUT &AF,8:PUT &A3,&80
3780 PUT &AB,left%:PUT &AC,right%:PUT &AD,hold%:PUT &AE,volume%
3790 PUT &AF,select%:PROCsoundUnmap:soundReady%=0
3800 ENDPROC
3850 DEF PROCplay(effect%)
3860 active%=effect%:segment%=5:baseFrame%=0:prevFrame%=-1
3870 playing%=1:soundStart%=TIME:PROCtickSound
3880 ENDPROC
3900 DEF PROCtickSound
3910 LOCAL frame%,age%,count%,dur%,from%,to%,pitch%,wave%
3920 IF playing%=0 THEN ENDPROC
3930 frame%=(TIME-soundStart%)*3 DIV 5
3940 IF frame%=prevFrame% THEN ENDPROC
3950 prevFrame%=frame%:count%=5+6*(active%?4)
3970 IF segment%=count% THEN PROCvoice(0,0,&80):playing%=0:ENDPROC
3980 dur%=active%?(segment%+1):age%=frame%-baseFrame%
3990 IF age%>=dur% THEN baseFrame%=baseFrame%+dur%:segment%=segment%+6:GOTO 3970
4010 from%=FNword(active%+segment%+2):to%=FNword(active%+segment%+4)
4020 pitch%=INT((from%+(to%-from%)*age%/dur%)*65536/44091)
4030 wave%=active%?segment% OR &80
4040 PROCvoice(pitch%,wave%,1)
4050 ENDPROC
4100 DEF PROCvoice(pitch%,wave%,vol%)
4110 LOCAL selected%
4120 PROCsoundMap:selected%=GET(&AF):PUT &AF,8
4130 PUT &A0,pitch% MOD 256:PUT &A1,pitch% DIV 256
4140 PUT &A2,wave%:PUT &A3,vol%
4150 PUT &AF,selected%:PROCsoundUnmap
4160 ENDPROC
4200 DEF PROCsoundMap
4210 soundBank%=GET(&8E):soundMapped%=1:PUT &8E,3
4220 ENDPROC
4250 DEF PROCsoundUnmap
4260 PUT &8E,soundBank%:soundMapped%=0
4270 ENDPROC
4300 DEF PROCallocate
4310 LOCAL id%,largest%
4320 FOR id%=0 TO 8:PROCheader(id%)
4330 IF packedSize%>largest% THEN largest%=packedSize%
4340 NEXT
4350 DIM encoded% largest%+1
4360 ENDPROC
4400 DEF PROCheader(id%)
4410 LOCAL start%
4420 start%=9000+100*id%:RESTORE start%:READ assetSize%,packedSize%
4430 IF assetSize%>=0 OR packedSize%<1 THEN reason$="BAD PACKED ASSET "+STR$(id%):GOTO 320
4440 assetSize%=-assetSize%
4450 ENDPROC
4500 DEF PROCtransfer(target%,count%)
4510 LOCAL take%
4520 IF count%>assetLeft% THEN GOTO 320
4530 take%=count%:IF take%>128 THEN take%=128
4540 D%=target% DIV 256:E%=target% MOD 256:B%=take%:CALL unrun%
4550 IF decodeState%?6 THEN GOTO 320
4560 assetLeft%=assetLeft%-take%:target%=target%+take%:count%=count%-take%
4570 IF count%>0 THEN GOTO 4530
4580 ENDPROC
5000 DEF PROCdecoder
5010 REM Decode a DATA string into DE, then expand runs for the loaders.
5020 LOCAL pass%
5030 FOR pass%=0 TO 2 STEP 2:P%=decoder%
5040 [OPT pass%
5050 LD L,(IX+2):LD H,(IX+3):INC HL:INC HL
5060 LD A,(HL):INC HL:LD H,(HL):LD L,A
5080 .quad%
5090 CALL digit%:JR C,bad64%
5100 RLCA:RLCA:LD C,A
5110 CALL digit%:JR C,bad64%
5120 PUSH AF:RRCA:RRCA:RRCA:RRCA:AND 3:OR C:LD (DE),A:INC DE:POP AF
5130 RLCA:RLCA:RLCA:RLCA:AND &F0:LD C,A
5140 CALL digit%:JR C,bad64%
5150 PUSH AF:RRCA:RRCA:AND 15:OR C:LD (DE),A:INC DE:POP AF
5160 RRCA:RRCA:AND &C0:LD C,A
5170 CALL digit%:JR C,bad64%
5180 OR C:LD (DE),A:INC DE:DJNZ quad%:RET
5190 .digit%
5200 LD A,(HL):INC HL
5210 CP 61:JR Z,pad64%
5220 CP 43:JR Z,plus64%
5230 CP 47:JR Z,slash64%
5240 CP 48:JR C,err64%
5250 CP 58:JR C,num64%
5260 CP 65:JR C,err64%
5270 CP 91:JR C,upper64%
5280 CP 97:JR C,err64%
5290 CP 123:JR NC,err64%
5300 SUB 71:RET
5310 .num64% ADD A,4:RET
5320 .upper64% SUB 65:RET
5330 .plus64% LD A,62:OR A:RET
5340 .slash64% LD A,63:OR A:RET
5350 .pad64% XOR A:RET
5360 .err64% SCF:RET
5370 .bad64% LD A,1:LD (decodeState%+6),A:RET
5380 .unrun% LD HL,(decodeState%)
5381 .readRun% LD A,(decodeState%+4):OR A:JR NZ,emitRun%
5382 CALL streamByte%:JR C,bad64%:CP 255:JR NZ,storeByte%
5383 CALL streamByte%:JR C,bad64%:OR A:JR Z,bad64%:LD (decodeState%+4),A
5384 CALL streamByte%:JR C,bad64%:LD (decodeState%+5),A:LD A,(decodeState%+4)
5385 .emitRun% DEC A:LD (decodeState%+4),A:LD A,(decodeState%+5)
5386 .storeByte% LD (DE),A:INC DE:DJNZ readRun%:LD (decodeState%),HL:RET
5387 .streamByte% LD A,(decodeState%+2):CP L:JR NZ,fetchByte%
5388 LD A,(decodeState%+3):CP H:SCF:RET Z
5389 .fetchByte% LD A,(HL):INC HL:OR A:RET
5390 ]
5400 NEXT:ENDPROC
9000 DATA -2048,839
9001 DATA "//8AAP8PAgH/DwIBAgID/wwCAf8PAgH/DwIB/w8CAf8PAgH/DwIB/w8CAf8PAgH/"
9002 DATA "DwIB/w8CAf8PAgH/DwIB/w8C/xEB/xAG/xAEAwX/DAMF/xMD/wwE/wQDBAQDBAME"
9003 DATA "AwQDBAME/wQDBAQDBAMEAwQDBAME/wQDBAQDBAMEAwQDBAME/wQDBAQDBAMEAwQD"
9004 DATA "BAME/wQDBAQDBAMEAwQDBAME/wQD/wwE/wQD/wwEAwMDBf8MAwUD/xACAf8PA/8Q"
9005 DATA "Af8PAgH/DwIBAgL/BAj/BAn/BAgCAQICCP8KCggCAQICCP8KCggCAQICCP8KCggC"
9006 DATA "AQICCf8KCgkCAQICCf8ECggI/wQKCQIBAgIJ/wQKCAj/BAoJAgECAgn/CgoJAgEC"
9007 DATA "Agj/CgoIAgECAgj/CgoIAgECAgj/CgoIAgECAv8ECP8ECf8ECAIB/w8C/xEB/wYA"
9008 DATA "/wQO/w0ACP8MAP8EBwgHBwf/BwD/Cgf/BgAH/wgKB/8FAAkHCgoICgoICgoHCf8E"
9009 DATA "AAkH/wgKBwn/BAAJB/8ICgcJ/wQACf8KBwn/BAAJBwf/BggHBwn/BAAJCQf/BggH"
9010 DATA "CQn/BQAJCf8GCAkJ/wYABQUF/wQIBQUF/wYABQUF/wQABQUF/wYABQUF/wQABQUF"
9011 DATA "/zUA/wsLDf8EAAsP/wcLDgsN/wQACwv/BgwODg4N/wQACwv/BQwODg4LDf8EAAsL"
9012 DATA "/wQMDg4ODAsN/wQACwsMDAwODg4MDAsN/wQACwsMDA4ODgwMDAsN/wQACwsMDg4O"
9013 DATA "/wQMCw3/BAALCw4ODv8FDAsN/wQACw4ODv8FDA8LDf8EAA4ODv8ICw3/BAANDv8K"
9014 DATA "Df9EAP8LCAr/BAAID/8HCAcICv8EAAgI/wYJBwcHCv8EAAgI/wUJBwcHCAr/BAAI"
9015 DATA "CP8ECQcHBwkICv8EAAgICQkJBwcHCQkICv8EAAgICQkHBwcJCQkICv8EAAgICQcH"
9016 DATA "B/8ECQgK/wQACAgHBwf/BQkICv8EAAgHBwf/BQkPCAr/BAAHBwf/CAgK/wQACgf/"
9017 DATA "Cgr/ZQD/CgP/BgAD/wgBA/8GAAMB/wYEAQP/BgAD/wgBA/8GAAMB/wYEAQP/BgAD"
9018 DATA "/wgBA/8GAAMB/wYEAQP/BgD/CgP/QwA="
9100 DATA -32,32
9101 DATA "5RAmEWgZ6iGtMtFb1Xw7x1ZWzyNmEWrtx6LGadH+u+8="
9200 DATA -2912,980
9201 DATA "//8A//8A//8A//8A//8A/2sAAYABgAGAAYAf+B/4AYABgAGAAYD/NAAf+B/4/zEA"
9202 DATA "GAAYABgAGABgAGABgAGABgAGABgAGAAYABj/BQAH4Afg/wUYeBh4GZgZmB4YHv8F"
9203 DATA "GAfgB+D/BAABgAGAB4AHgAGAAYABgAGAAYABgAGAAYAH4Afg/wQAB+AH4P8EGAAY"
9204 DATA "ABgB4AHgBgAGABgAGAAf+B/4/wQAH+Af4AAYABgAGAAYB+AH4AAYABgAGAAYH+Af"
9205 DATA "4P8FAGAAYAHgAeAGYAZgGGAYYB/4H/gAYABgAGAAYP8EAB/4H/gYABgAGAAYAB/g"
9206 DATA "H+AAGAAYABgAGB/gH+D/BAAH4AfgGAAYABgAGAAf4B/g/wgYB+AH4P8EAB/4H/gA"
9207 DATA "GAAYAGAAYAGAAYAGAAYABgAGAAYABv8FAAfgB+D/CBgH4Afg/wgYB+AH4P8EAAfg"
9208 DATA "B+D/CBgH+Af4ABgAGAAYABgH4Afg/+QAB+AH4P8IGB/4H/j/DBj/BAAf4B/g/wgY"
9209 DATA "H+Af4P8IGB/gH+D/BAAH+Af4GAAYABgAGAAYABgAGAAYABgAGAAH+Af4/wQAH+Af"
9210 DATA "4P8UGB/gH+D/BAAf+B/4GAAYABgAGAAf4B/gGAAYABgAGAAf+B/4/wQAH/gf+BgA"
9211 DATA "GAAYABgAH+Af4BgAGAAYABgAGAAY/wUAB/gH+BgAGAAYABgAGfgZ+P8IGAf4B/j/"
9212 DATA "BAD/DBgf+B/4/wwY/wQAB+AH4AGAAYABgAGAAYABgAGAAYABgAGAB+AH4P8EAAH4"
9213 DATA "AfgAYABgAGAAYABgAGAYYBhgGGAYYAeAB4D/BAD/BRhgGGAZgBmAHgAeABmAGYAY"
9214 DATA "YBhg/wQY/wQAGAAYABgAGAAYABgAGAAYABgAGAAYABgAH/gf+P8EAP8EGB54HngZ"
9215 DATA "mBmYGZgZmP8MGP8EAP8EGB4YHhgZmBmYGZgZmBh4GHj/CBj/BAAH4Afg/xQYB+AH"
9216 DATA "4P8EAB/gH+D/CBgf4B/gGAAYABgAGAAYABj/BQAH4Afg/wwYGZgZmBhgGGAHmAeY"
9217 DATA "/wQAH+Af4P8IGB/gH+AZgBmAGGAYYP8EGP8EAAf4B/gYABgAGAAYAAfgB+AAGAAY"
9218 DATA "ABgAGB/gH+D/BAAf+B/4AYABgAGAAYABgAGAAYABgAGAAYABgAGA/wQA/xgYB+AH"
9219 DATA "4P8EAP8UGAZgBmABgAGA/wQA/wwYGZgZmBmYGZgeeB54/wQY/wQA/wgYBmAGYAGA"
9220 DATA "AYAGYAZg/wgY/wQA/wgYBmAGYAGAAYABgAGAAYABgAGAAYD/BAAf+B/4ABgAGABg"
9221 DATA "AGABgAGABgAGABgAGAAf+B/4AAA="
9300 DATA -96,46
9301 DATA "/w0C/woBAgIBAwMC/wYBAgIBAQEC/wYBAgL/CgECAgEBAQL/BgECAv8KAf8NAg=="
9400 DATA -96,27
9401 DATA "/w3/B/8Y/wX/D/8F/w3/BP8J/wf/A/8H/w3/"
9500 DATA -96,61
9501 DATA "/w0C/wQBAgEBAwEBAgL/BAECAQEDAQECAv8EAQIBAQMBAQICAQEC/wQBAgEBAgL/"
9502 DATA "BwECAQECAv8KAf8NAg=="
9600 DATA -96,31
9601 DATA "/w3/B/8M/wX/JP8F/wH/Bf8I/wT/A/8H/wP/B/8N/w=="
9700 DATA -17,17
9701 DATA "WlNGAQIDA9IAeAABBaoAWgA="
9800 DATA -23,23
9801 DATA "WlNGAQMBBf4BbAIBBZ4CDAMBB3oDXAM="
