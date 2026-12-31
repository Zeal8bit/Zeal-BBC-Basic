10 REM Zeal BBC BASIC asset packer
20 source%=0:asset%=0:out%=0
30 ON ERROR GOTO 9100
40 PRINT "Zeal BBC BASIC asset packer"
50 INPUT LINE "Input BBC program: " source$
60 INPUT LINE "Asset file: " asset$
70 INPUT LINE "New BBC program: " out$
80 INPUT "First DATA line (0 for automatic): " requested
85 INPUT "Encoding (0 hex, 1 compact): " encoding
90 IF source$="" OR asset$="" OR out$="" THEN PROCfail("Enter all three paths")
100 IF encoding<>0 AND encoding<>1 THEN PROCfail("Use encoding 0 or 1")
110 compact%=(encoding=1)
115 IF compact% THEN DIM triplet% 2
120 REM Check before opening either input, so an alias can be opened for reading.
130 test%=OPENIN(out$)
140 IF test% THEN CLOSE#test%:PROCfail("Output already exists. Use a new name")
150 source%=OPENIN(source$)
160 IF source%=0 THEN PROCfail("Cannot open BBC program")
170 sourceBytes%=EXT#source%
180 PRINT "Checking BBC program. Please wait.":PROCscan
190 packedBytes%=end%+3
200 PROCprepareAsset
205 IF packError$<>"" THEN PROCfail(packError$)
210 PTR#source%=0
220 out%=OPENOUT(out$)
230 IF out%=0 THEN PROCfail("Cannot create output")
240 PRINT "Copying BBC program. Please wait.":PROCcopy:CLOSE#source%:source%=0
250 PROCwriteAsset
260 INPUT LINE "Next asset (blank to finish): " asset$
270 IF asset$="" THEN GOTO 320
280 INPUT "First DATA line (0 for automatic): " requested
290 PROCprepareAsset
292 IF packError$<>"" THEN PRINT packError$:GOTO 260
295 PROCwriteAsset
300 GOTO 260
320 IF packedBytes%>HIMEM-PAGE-256 THEN PRINT "Packed file may be too large to load here."
380 BPUT#out%,0:BPUT#out%,255:BPUT#out%,255
390 CLOSE#out%
392 verify%=OPENIN(out$)
394 IF verify%=0 THEN PROCfail("Cannot reopen output to verify it")
396 written%=EXT#verify%:CLOSE#verify%
398 IF written%<>packedBytes% THEN PROCfail("Output length mismatch")
399 out%=0
420 PRINT "Saved ";out$
440 PRINT "Packed program bytes ";STR$(packedBytes%)
450 END
500 DEF PROCprepareAsset
510 LOCAL encoded%,newSize%
515 packError$=""
520 IF requested<0 OR requested>65535 THEN packError$="Use line 0 to 65535":GOTO 655
530 IF requested<>INT(requested) THEN packError$="Use a whole line number":GOTO 655
540 first%=requested
550 IF first%=0 THEN first%=last%+1
560 IF first%<=last% THEN packError$="First DATA line must follow line "+STR$(last%):GOTO 655
565 IF asset$=out$ THEN packError$="Use a different file as the asset":GOTO 655
570 asset%=OPENIN(asset$)
580 IF asset%=0 THEN packError$="Cannot open asset":GOTO 655
590 assetBytes%=EXT#asset%:chunks%=(assetBytes%+31) DIV 32
600 size$=STR$(assetBytes%):encoded%=2*assetBytes%
610 IF compact% AND assetBytes%>0 THEN PROCmeasure
620 IF first%+chunks%>65535 THEN packError$="Not enough DATA line numbers":GOTO 655
630 newSize%=packedBytes%+6+LEN(size$)+8*chunks%+encoded%
640 IF newSize%>65535 THEN packError$="Packed program exceeds 65535 bytes":GOTO 655
645 packedBytes%=newSize%
650 ENDPROC
655 IF asset% THEN CLOSE#asset%:asset%=0
658 ENDPROC
660 DEF PROCmeasure
662 PRINT "Checking ";asset$;". Please wait."
665 PROCscanRuns(FALSE):PTR#asset%=0
670 packedAssetBytes%=streamBytes%:chunks%=(packedAssetBytes%+47) DIV 48
675 size$="-"+size$+","+STR$(packedAssetBytes%):encoded%=4*((packedAssetBytes%+2) DIV 3)
680 ENDPROC
700 DEF PROCwriteAsset
710 PRINT "Packing ";assetBytes%;" asset bytes. Please wait."
720 PROCdata(first%,size$)
730 IF assetBytes%=0 THEN GOTO 770
740 IF compact% THEN PROCcompact ELSE PROCpack
770 IF PTR#asset%<>assetBytes% OR (NOT EOF#asset%) THEN PROCfail("Asset size changed")
780 CLOSE#asset%:asset%=0:last%=first%+chunks%
790 PRINT "RESTORE ";STR$(first%);"   Asset bytes ";STR$(assetBytes%)
800 ENDPROC
1000 DEF PROCscan
1010 REM Record length includes itself, the little-endian line number and LF.
1020 LOCAL length%,number%,lo%,hi%,tail%
1030 last%=0:end%=0
1040 IF sourceBytes%-end%<3 THEN PROCfail("Missing BBC end marker")
1050 length%=BGET#source%
1070 IF length%=0 THEN GOTO 1190
1080 IF length%<4 OR length%>sourceBytes%-end%-3 THEN PROCfail("Bad BBC record length")
1090 lo%=BGET#source%:hi%=BGET#source%:number%=lo%+256*hi%
1100 IF number%<=last% THEN PROCfail("BBC line numbers must increase")
1110 PTR#source%=end%+length%-1
1120 tail%=BGET#source%
1130 IF tail%<>10 THEN PROCfail("BBC record missing line ending")
1140 end%=end%+length%:last%=number%
1150 GOTO 1040
1190 lo%=BGET#source%:hi%=BGET#source%
1200 IF lo%<>255 OR hi%<>255 OR end%+3<>sourceBytes% THEN PROCfail("Bad BBC end marker")
1210 ENDPROC
1300 DEF PROCcopy
1310 LOCAL i%,byte%,marker%,lo%,hi%
1315 IF end%=0 THEN GOTO 1350
1320 FOR i%=1 TO end%
1330 byte%=BGET#source%:BPUT#out%,byte%
1340 NEXT
1350 marker%=BGET#source%:lo%=BGET#source%:hi%=BGET#source%
1360 IF marker%<>0 OR lo%<>255 OR hi%<>255 OR (NOT EOF#source%) THEN PROCfail("BBC program size changed")
1370 ENDPROC
1500 DEF PROCpack
1510 LOCAL line%,i%,byte%,hex$,chunk$
1520 hex$="0123456789ABCDEF":line%=first%+1:chunk$=""
1530 FOR i%=1 TO assetBytes%
1540 byte%=BGET#asset%
1550 chunk$=chunk$+MID$(hex$,byte% DIV 16+1,1)+MID$(hex$,byte% MOD 16+1,1)
1560 IF LEN(chunk$)=64 OR i%=assetBytes% THEN PROCdata(line%,CHR$(34)+chunk$+CHR$(34)):line%=line%+1:chunk$=""
1570 NEXT
1580 ENDPROC
1600 DEF PROCcompact
1610 alphabet$="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
1620 line%=first%+1:chunk$="":fill%=0
1630 PROCscanRuns(TRUE)
1640 IF streamBytes%<>packedAssetBytes% THEN PROCfail("Asset changed while packing")
1650 IF fill%>0 THEN PROCquartet
1660 IF LEN(chunk$)>0 THEN PROCdata(line%,CHR$(34)+chunk$+CHR$(34))
1670 ENDPROC
1700 DEF PROCdata(line%,body$)
1710 REM DATA token &DC, one space, then the numeric or quoted field.
1720 LOCAL i%
1730 BPUT#out%,LEN(body$)+6
1740 BPUT#out%,line% MOD 256:BPUT#out%,line% DIV 256
1750 BPUT#out%,&DC:BPUT#out%,32
1760 FOR i%=1 TO LEN(body$):BPUT#out%,ASC(MID$(body$,i%,1)):NEXT
1770 BPUT#out%,10
1780 ENDPROC
1800 DEF PROCscanRuns(write%)
1810 LOCAL i%,value%,next%,run%
1820 streamBytes%=0:value%=BGET#asset%:run%=1
1830 IF assetBytes%=1 THEN GOTO 1890
1840 FOR i%=2 TO assetBytes%
1850 next%=BGET#asset%
1860 IF next%=value% AND run%<255 THEN run%=run%+1 ELSE PROCemitRun(value%,run%,write%):value%=next%:run%=1
1870 NEXT
1890 PROCemitRun(value%,run%,write%)
1900 ENDPROC
2000 DEF PROCemitRun(value%,run%,write%)
2010 LOCAL j%
2020 IF value%=255 OR run%>=4 THEN GOTO 2070
2030 streamBytes%=streamBytes%+run%
2040 IF NOT write% THEN ENDPROC
2050 FOR j%=1 TO run%:PROCcompactByte(value%):NEXT
2060 ENDPROC
2070 streamBytes%=streamBytes%+3
2080 IF write% THEN PROCcompactByte(255):PROCcompactByte(run%):PROCcompactByte(value%)
2090 ENDPROC
2100 DEF PROCcompactByte(value%)
2110 triplet%?fill%=value%:fill%=fill%+1
2120 IF fill%=3 THEN PROCquartet
2130 ENDPROC
2200 DEF PROCquartet
2210 LOCAL a%,b%,c%,third$
2220 a%=triplet%?0:b%=0:c%=0:third$="=="
2230 IF fill%>=2 THEN b%=triplet%?1:third$=MID$(alphabet$,(b% MOD 16)*4+1,1)+"="
2240 IF fill%=3 THEN c%=triplet%?2:third$=MID$(alphabet$,(b% MOD 16)*4+c% DIV 64+1,1)+MID$(alphabet$,c% MOD 64+1,1)
2250 chunk$=chunk$+MID$(alphabet$,a% DIV 4+1,1)+MID$(alphabet$,(a% MOD 4)*16+b% DIV 16+1,1)+third$
2260 fill%=0
2270 IF LEN(chunk$)=64 THEN PROCdata(line%,CHR$(34)+chunk$+CHR$(34)):line%=line%+1:chunk$=""
2280 ENDPROC
9000 DEF PROCfail(message$)
9010 PRINT message$
9020 GOTO 9140
9100 ON ERROR OFF
9120 REPORT:PRINT
9140 IF out% THEN PRINT "Output may be incomplete. Discard ";out$
9150 END
