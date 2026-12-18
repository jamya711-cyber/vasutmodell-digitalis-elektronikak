
	list		p=12f1840		; list directive to define processor
	#include	<P12F1840.inc>	; processor specific variable definitions
;	
	errorlevel  -302        ; suppress message 302 from list file--> nem sikoltozik a korrekt bank-váltásért!
	errorlevel  -306        ; suppress message 306 from list file--> nincs "kroszin-pécs" wórnyingolás!
	errorlevel	-202		; suppress message 306 from list file--> nem pofázik ha DE-t használok DW helyett!
;	errorlevel	-208		; suppress message 208 from list file--> nem sikítozik a túl hosszú cimkék miatt!
	errorlevel	-303		; AHÜLYEBAROMÁLLATFASZKALAPv8.92 ilyen üzenetét tiltja--> Program word too large.  Truncated to core size. (C984)
;
    __CONFIG _CONFIG1, _FOSC_INTOSC & _WDTE_OFF & _PWRTE_ON & _MCLRE_OFF & _CP_OFF & _CPD_OFF & _BOREN_NSLEEP & _CLKOUTEN_OFF & _IESO_OFF & _FCMEN_OFF
    __CONFIG _CONFIG2, _WRT_OFF & _PLLEN_OFF & _STVREN_OFF & _BORV_HI & _LVP_OFF
;
	;  '_MCLRE_OFF' kell ahhoz, hogy az RA3(4.láb) digitál-in lehessen!! Vagy talán mégsem????? DE IGEN!!!!!
	;  '_MCLRE_OFF' -fal nem engedte felprogramozni !!???!! ===> DE EZT A PIC-et EZ AZ MPLAB MÁR GOND NÉLKÜL FELPROGRAMOZZA !!!!!!!!!!!!!
; 
	; FIGYUSZ ÖREG: a stack-pointer (STKPTR==$0FED) az utóljára betett (pl. CALL-lal) visszatérési cimre mutat.
	; ezért egy újabb CALL esetén elõször növeli a STKPTR értékét, majd berakja a visszatérõ cimet.
	; RETURN esetén elõbb kiveszi a visszatérési cimet (és a PC-be tölti), majd csökkenti a STKPTR értékét.
;
	; NAMOST: a "MOVIW INDFn" csak akkor olvassa a program-flash-memóriát, ha "ORG xxxx + CIMKE"-vel van odamutatva: 
	;     Pl: "key_matrix ORG 2100" a végén, és a programban: "MOVLW HIGH(key_matrix) + MOVWF FSRnH" 
	;     De ha az elején mondom neki hogy:
	;     "key_matrix EQU 2100", majd pedig: "MOVLW HIGH(key_matrix) + MOVWF FSRnH" ----> akkor a folyamatos-generál-RAM-ot olvassa.
	;     És persze akkor is a folyamatos-generál-RAM-ot olvassa, ha: "MOVLW 21 + MOVWF FSRnH" használok.
	;     Viszont ha: "MOVLW A1 + MOVWF FSRnH" használok, ----> akkor megint csak a program-flash-memóriát olvassa.(mert a 7.bit==1)
	;		A "MOVWI INDFn" utasitással ÍRNI is lehet a folyamatos-generál-RAM-ot, de a program-flash-memóriát NEM!!
	;	  NONÉZDCSAK: ha a teljes FSRxH/FSRxL-vel cimzek NEM $2000 felettit, hanem pl. $00D0-t, akkor is használható pl. az INDFx++
	;	              utasitás, BÁRMELY BANKBAN persze BANKVÁLTÁS/BEÁLLITÁS NÉLKÜL.
;
	; NOTEHÁT: ebben a PICben a PWM1 2 lábon jöhet ki (standard és half-bridge illetve steering módban)--> P1A+P1B.
	; FIGYEJJÉCSAK BAMMEG: ha teljes #FF-et irok a CCPR1L-be, akkor is van a periódus végén egy 16usec(==1db TMR2-periódus értéke) SZÜNET!!!	
;
	;=====>> 16MHz-el brütyög!!!!
;
	;-----> ITT az alábbi módon történt a PWM-ek felhasználása:
	;			CCP1: Simple mód(P1B), idõalapja TMR2 with 15625 Hz, Duty by CCPR1L----> MOTOR PWM-vezérlése!
;
;
	;::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
	radix HEX
	expand
;	......................
	#define PROGRAMMER		; engedélyezd, ha BEÉGETNI akarod!!!!	Tegyél elé ";"-jelet, ha csak DEBUGGOLOD!	
;ÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ
; Az "#include	<P12F1840.inc>" kiegészitései---->
INDF	EQU	INDF0
;
;ÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ
;
;************************************************************************************
;***** VARIABLE DEFINITIONS**********************************************************
;************************************************************************************
; GENERAL-SHADOW & DELAY-VARIABLES-->
SSP_bank			EQU	SSP1BUF
;................................
delay_cntr_bank		EQU	  LATA	; a 2.bank "banksel"-hivatkozása!!!
;................................
delay_cntr1	  		EQU	  016F	; 
delay_cntr2	  		EQU	  016E	; 
delay_cntr_basic	EQU	  016D	; idõ-számlálók a 2. bankban
;
;	$0160...$016C még nem használt!
;	$0120...$015F között a Slow-Fade 64db átkonvertált értékei vannak a RAM-ban, itt a 2.bankban!!
;
;--------------------------------
;DCC-SIGNAL RECEIVING BYTE-VARIABLES IN RAM----->		
addr		  EQU	  60		; innen dolgozzuk fel a MOST-ÉRKEZETT DCC-parancsot = $60...$65
cmd1		  EQU	  addr+1
cmd2		  EQU	  addr+2
cmd3		  EQU	  addr+3
cmd4		  EQU	  addr+4	; == $64 cimen van
cmd_qty		  EQU	  addr+5	; == $65 a bájt-darabszám a MOST-ÉRKEZETT ÚJ DCC-parancsban (a CIM és CHECK nélkül!).
addr_MSB	  EQU 	  66		; == $66 cimen van a 2-bájtos(14-bites) cim felsõ 6db MSB-bit-je.
;
;	$67...$6F lásd itt alább!
;--------------------------------
DCC_bank	  EQU	  OPTION_REG	; az 1.bank "banksel"-hivatkozása!!!
;................................
addr_MSB_rx	  EQU 	  00DF		; == $DF: DCC-vétel alatti helye a MOST-VÉTEL-ALATT-LÉVÕ DCC-parancsnak = $DF...$E7 az 1.bankban
addr_rx		  EQU	  addr+80	; == $E0
cmd1_rx		  EQU	  addr_rx+1
cmd2_rx		  EQU	  addr_rx+2
cmd3_rx		  EQU	  addr_rx+3
cmd4_rx		  EQU	  addr_rx+4	; == $E4 cimen van.	
check_rx	  EQU	  addr_rx+5	; == $E5 cimen van, maximum idáig töltõdik fel az újonnan vett paranccsal(6 bájtos parancs esetén!).Az 1.bankban
cmd_qty_rx	  EQU	  addr_rx+6	; == $E6: a vett parancshossz számlálója az 1.bankban.
XOR_check	  EQU	  addr_rx+7	; == $E7: a vett bájtok XOR-jai itt gyûlnek össze az 1.bankban, végül: ==00 kell lennie!
;....................................
addr_MSB_old  EQU	  00E8			; == $E8...$EE = összehasonlitás céljára õrzik a JELENLEG-MÉG-ÉRVÉNYES parancsot az 1.bankban!
addr_old	  EQU	  addr_MSB_old+1		
cmd1_old	  EQU	  addr_MSB_old+2
cmd2_old	  EQU	  addr_MSB_old+3
cmd3_old	  EQU	  addr_MSB_old+4
cmd4_old	  EQU	  addr_MSB_old+5	; == $ED cimen van.
cmd_qty_old	  EQU	  addr_MSB_old+6	; == $EE: a JELENLEG-MÉG-ÉRVÉNYES parancs hossza az 1.bankban!
RX_byte		  EQU 	  00EF				; == $EF: az éppen vétel alatt lévõ bájt bitjei itt gyûlnek össze az 1.bankban!
;........................................
;addr_MSB_rx	  		EQU 00DF	; már használva--> lásd odafent!!!!!!!!
packet_status			EQU 00DE	; a DCC-parancs vételének pillanatnyi sorrendi-állapotát mutatja az 1.bankban!
pkt.bit_RX_status		EQU	00DD	; a BIT/BÁJT/PACKET-vétellel kapcsolatos FLAG-ek helye az interrupt alatt az 1.bankban!
flags_forDCC.ADC.PWR	EQU 00DC 	; a DCC-parancs vételével, az ADC-méréssel és a tápellátással kapcsolatos egyéb jelzõk helye az 1.bankban!
flags_forPWMmode		EQU	00DB	; a CV53 (PWM_mode) másolata---> a motor-PWM-mel kapcsolatos jelzõk az 1.bankban!
preamble_cntr			EQU 00DA	; a minimálisan szükséges preamble-fél-bitek leszámlálója az IRQ-ban.
FSR0L_shadow			EQU	00D9	; az interrupton kivül ebben õrzöm az IRQ-ban használt bájt-lerakás-mutatót az 1.bankban!

BEMF_meas_period_cntr	EQU	00D8	; ez számol 215-ig/250-ig/256-ig a motor-kikap és BEMF-mV mérés idõzitéséhez az IRQ-ban!
sec_BEMF_period_cntr	EQU	00D7	; a fenti számlálót segiti, hogy 000...255 tartományban maradhasson(4/3-al osztja)!
target_mV_CUTOFF_limit	EQU	00D6	; a CV10 (redukált BEMFcutout) másolata az IRQ számára(is). Letöltve az EEPROM-ból!
target_mV.1				EQU	00D5	; a 0.banki "target_mV" normalizált célérték 1.banki másolata! Mert kell az IRQ-ban is! 

DCCbank_cntr			EQU 00D4	; összehasonlitáshoz és átpakoláshoz használt számláló a "DCC_bank"-ban! Esetleg máshoz is!!
motorPWM_@LOfreqPWM		EQU	00D3	; a LO-frekvenciás PWM(~67 Hz) használatakor ekkora kitöltés(15625Hz-es) kerülhet a CCPR1L-be!	(CV115-rõl).
xxx_inDCC				EQU	00D2	;
cmd_qty_rx_IRQ			EQU	00D1	; hosszú-idejû rutinok alatt újabb paket vétele a "cmd_qty_rx"-et NULLÁZZA--> ez az áttöltésnél hibát okoz!! 
;----------------------------------------
main_cntr.4msec			EQU	00D0	; generális ütemezett számláló [gyorsitás-lassitáshoz/seb.terhelés.szabályozáshoz/effektekhez] az 1.bankban!
main_cntr.4msec_limit	EQU d'91'	; 91 * 44usec = 4004 usec.
motor_STOP_time_preset	EQU	d'215'	; ha a "BEMF_meas_period_cntr" átlépi ezt az értéket, akkor megtörténik a motor-kikapcsolása!
BEMF_meas_time_preset	EQU	d'250'	; ha a "BEMF_meas_period_cntr" átlépi ezt az értéket, akkor indul egy újabb BEMF-mV by ADC-mérés!
;======>> a fenti két esemény közötti idõ alatt csillapodik le a motor-kikapcsolási zavar: (250-215)*(4/3)*44usec= 2,053msec!!
;============================================
;LÁMPÁK SOFT-PWM VEZÉRLÉSÉHEZ in DCC_BANK---->
lumin_cntr			EQU	00CF	; soft-PWM számláló, mely az IRQ-ban folyamatosan össze van hasonlítva az ACTUAL-lal és a LIMIT-tel!
RHTlumin_ACTUAL		EQU	00CE	; a mindenkori aktuális érték, amelynek elérésekor a soft-PWM KIkapcsolja a JOBB-oldali lámpákat!!
LFTlumin_ACTUAL		EQU	00CD	; a mindenkori aktuális érték, amelynek elérésekor a soft-PWM KIkapcsolja a BAL-oldali lámpákat!!
								; fentiek folyamatosan változnak az Effektek során, és a Slow-Fade folyamán is!!
;
;	$00C0...$00CC még nem használt!
;	$00A0...$00BF között a "target-mV" 28db (ITT a "refresh_RAM"-ban leredukált) értékei vannak bemásolva az EEPROMból ide az 1.bankba(+ még 3db)!
;
;------------------------------------
;
;============================================
;DCC-SIGNAL RECEIVING FLAGS in DCC_BANK---->	
;............................................
#define	RX_bit			pkt.bit_RX_status,7	; ---> az éppen MOST vett bit!!
#define	byte_ready		pkt.bit_RX_status,6	; 1-el jelzi, hogy kész egy újabb bájt.
#define	pkt_first_byte	pkt.bit_RX_status,5	; 1-el jelzi, hogy a packet elsõ(CIM) bájtját vettük éppen/most következik.
#define	previous_level	pkt.bit_RX_status,4	; az elõzõ DCC-szintet õrzi.
previous_level_bit	EQU	4
previous_level_mask	EQU	b'00010000'
#define	in_syncron		pkt.bit_RX_status,3	; 1-el jelezzük, hogy már szinkronra álltunk, vagyis már a bájt-vétel folyik.
; BIT 2./1./0.---> IRQ_cntr: a bekövetkezett IRQ-k darabszámát számolja!
; Nem-szinkronozott(preamblek alatt) állapotban a félbit alatt[=2], szinkronozva pedig az egész bitek alatt[DCCbit=1--> 2/3, DCCbit=0--> 4/5]!!
#define	IRQ_cntr_MSB	pkt.bit_RX_status,2	; a fenti számláló MostSignificantBit(túlcsordulási) bitje.
#define	IRQ_cntr_MidSB	pkt.bit_RX_status,1	; a fenti számláló MiddleSignificantBit bitje.
#define	IRQ_cntr_LSB	pkt.bit_RX_status,0	; a fenti számláló LeastSignificantBit bitje.
;................................................
#define	packet_ready	flags_forDCC.ADC.PWR,7	; 1-el jelzi, hogy összeállt egy érvényes DCC-packet.
#define	pkt_room_free	flags_forDCC.ADC.PWR,7	; 0-val jelzi, hogy a fõprogram áthelyezte az elõzõleg vett packetot, jöhet egy újabb.
#define	div_by2_inIRQ	flags_forDCC.ADC.PWR,6	; hogy a 22usec-es IRQ-kban CSAK minden 2.-nál léptesse a "main_cntr.4msec"-ot...
div_by2_inIRQ_mask		equ	b'01000000'			; ...és a "BEMF_meas_period_cntr"-t!!
#define	equal_rx		flags_forDCC.ADC.PWR,5	; 0-val jelzi, ha a jelenlegivel NEM AZONOS az éppen most vett parancs.
#define	ADC_started		flags_forDCC.ADC.PWR,4	; 1-el jelzi, hogy egy ADC-mV-mérés el lett inditva. (de még nem biztos, hogy befejezõdött!)
#define	ADC_forbid		flags_forDCC.ADC.PWR,3	; 1-el jelzi, hogy az adott 15,1msec-os periódusban már megtörtént az ADC-mérés.
#define	digital_mode	flags_forDCC.ADC.PWR,2	; egyelõre SEHOL NINCS HASZNÁLVA!!!!!!!!
#define	analog_DCmode	flags_forDCC.ADC.PWR,1	; 1-el jelzi, ha SIMA EGYENFESZÜLTSÉGÛ ANALÓG-MÓDÚ a táplálás. Egyelõre NINCS HASZNÁLVA!!!!!!!!
#define	DIG_after_AN	flags_forDCC.ADC.PWR,0	; 1-es jelzi, hogy az ANALÓG módban lévõ dekóder egy érvényes DCC-parancsot vett: SEHOL HASZNÁLT!!!!
;................................................
#define	enabBEMFctrl.1	flags_forPWMmode,7	; a 0.bankban lévõ "cv_49" 0. bitjének a másolata ez itt az 1.bankban for IRQ! EEPROM-ból letöltve.
#define	motor_byHFpwm	flags_forPWMmode,6	; 1-el jelzi, ha nagyfrekis motor-PWM van konfigurálva! EEPROM-ból letöltve.
#define	analog_PWMmode	flags_forPWMmode,5	; 1-el jelzi, ha PWM-es(egyoldali PWM) ANALÓG-MÓDÚ a táplálás. Egyelõre NINCS HASZNÁLVA!!!! EEPROM-ból.
; BIT 4./3./2./1./0.---> ha a "target_mV.1" értéke az itt tárolt érték alá csökken, akkor átállunk LOW-PWM-es motormeghajtásra!! EEPROM-ból.
change_toLOWfreq_mask	EQU	b'00011111'		; mask a fenti eset eldöntéséhez.
;............................................
;----------------------------------------------------
#define	start_ADC_conversion	ADCON0,GO_NOT_DONE	; 1-essel inditja a konverziót,...
#define	ADC_conversion_ready	ADCON0,GO_NOT_DONE	; ...és 0-ra állitja a hardver, ha kész a konverzió.
;....................................................
#define t0ovr  	 	INTCON,TMR0IF	; a timer-0 túlcsordulását jelzi (minden bankban elérhetõ) 			
;....................................
;DCC-SIGNAL RECEIVING CONSTANTS---->		
Fosc					EQU	d'16'	; ==16 MHz 
main_sampling_period	EQU	d'44'	; ==44 usec
prescaler_rate_TMR0		equ	d'01'	; ennél a frekinél nem kell osztás ahhoz, hogy a TMR0-ba irandó beleférjen 1 bájtba!
MIN_preamble_nr			EQU	d'20'	; ==az elvárt preamble-félbitek minimális darabszáma:--->10db TELJES preamble-bit minimum.
max_cmd_length 			EQU	d'06'	; MAX 6 db parancsbájt jöhet (cim- és check-bájtokkal együtt!)
min_cmd_length 			EQU	d'03'	; MIN 3 db parancsbájt kell (cim- és check-bájtokkal együtt!)
;
;------------------------------------
;####################################
;MORE BYTE-VARIABLES IN RAM---->general!!
;................................
intcon_temp	  		EQU	  007F	; az IRQ visszaállitásához kell ez, mert EEPROM-irásnál letiltom az IRQ-t! A COMMON.bankban van!!
;
;	$7E...$70 nem használtak!
;
;................................
lampsSTAT			EQU	67	; a lámpák állapotával kapcsolatos jelzõk helye!
effect_cntr			EQU	68	; az "operation_on_effects"-rutinban számlál felfelé 4msec-onként, 0...255-->0... között!
speed_dep_cntr		EQU	69	; a "speed-dependent flashlight" effekthez szükséges segéd-számláló(a 4msec fõ-periódusidõt kétszeresre nyújtja).
GYRA_pointerRHT		EQU	6A	; a JOBB-GYRA-PWM-duty aktuális kiolvasási mutatója!
GYRA_pointerLFT		EQU	6B	; a BAL-GYRA-PWM-duty aktuális kiolvasási mutatója!
effect_BITs			EQU	6C	; amelyik bit==1--> az az effekt bekapcsolva! EEPROM-ból lehozva, de az F9...F12 gombok felülirhatják!!	
xx_6				EQU	6D	;
Vmin_cor.ted		EQU	6E	; a valódi Vmin helyett ezzel számolunk a "mV_by_spline"-rutinban!!	A "refresh_RAM"-rutinban van kiszámitva!
SlowFade_cntr		EQU 6F	; számláló a lágy-BE/KI-kapcsolási folyamathoz!	
;------------------------------------
;####################################
;MORE BYTE-VARIABLES IN RAM---->general!!
;............................
other_flags		EQU	5F	; ÁLLANDÓ hely: pl. a hibák(7.bit), és különféle jelzõk helye.
akku1		  	EQU	5E	; közbensõ mûveletekhez-1.
akku2		  	EQU	5D	; közbensõ mûveletekhez-2.
cntr1		  	EQU	5C	; GENERÁLIS számláló-1.-->6-cntr @ func-one;out-cycl @ msec.
cntr2		  	EQU	5B	; GENERÁLIS számláló-2.-->db-cntr @ cmd_ident;max-try @ totcmdrxd;cntr @ blinky;cntr @ CVspec.
multLSB		  	EQU	5A	;
divendLSB	  	EQU	5A	;
multMSB		  	EQU	59	;
divendMSB	  	EQU	59	;
cntr_cv		  	EQU	58	; GENERÁLIS számláló-3.-->cntr @ cvbitcalc;cntr @ multiply/divider, stb.
;
spd.dir_cmd	  	EQU	57	; ÁLLANDÓ helye a JELENLEG-MÉG-ÉRVÉNYES sebesség+irány adatnak:  1-dir-s0-s4---s3-s2-s1-s0		  
FL.FX_cmd	  	EQU	56	; ÁLLANDÓ helye a JELENLEG-MÉG-ÉRVÉNYES funkció-one+lámpa adatoknak:  0-FL-F4-F3-F2-F1-Lrr-Lfw
F5_F12_cmd	  	EQU	55	; ÁLLANDÓ helye a JELENLEG-MÉG-ÉRVÉNYES F5...F12 adatoknak:  F12-F11-F10-F9---F8-F7-F6-F5
changed_FL.FX 	EQU	54	; elõször az ÚJ parancs által megváltoztatott LOGIKAI FL/FX-biteket(==1 ha változott),...
;							; ...majd a CV33...CV38 általi átkódolás után a MEGVÁLTOZOTT HARDVER-bitek bitmintáját tartalmazza.
random			EQU	53	; a mindenkori számitott ál-véletlen értéket tartalmazza.		ITT MÉG SEMMIRE HASZNÁLT!!!!!!!!	
;
decoderSTAT	  	EQU	52	; $52= TÖK-ÁLLANDÓ-HELYe a DECODER-STATUS állapotjelzõ biteknek !!
cv_49		  	EQU	51	; $51= TÖK-ÁLLANDÓ-HELYe a BEMF/ABC/ACK/stb-konfigurációs biteknek !!
cv_29		  	EQU	50	; $50= TÖK-ÁLLANDÓ-HELYe a dekóder-konfigurációs bájtnak !! 
;--------------------------------
;################################	
;MORE BYTE-VARIABLES IN RAM---->for SPEED + BEMF_control!!
;................................
new_speed			EQU	4F	; az ÚJ sebességlépés (0...) 1....28====>>> TULAJDONKÉPPEN TÖK-FELESLEGES!!!!????--> EGYELÕRE!!!!
new_speed.256		EQU	4E	; az ÚJ -- 256-ra feltranszformált/normalizált -- sebesség-célérték.
new_speed.256_@dirchg	EQU 4D	; irányváltás utáni ÚJ normalizált sebesség-célérték(ha egyáltalán kell).
step_cntr.256		EQU	4C	; a mindenkori normalizált aktuális sebességlépés gyorsitás/lassitás alatt.
acce.dece_timer		EQU	4B	; az alábbi két érték valamelyikérõl számol lefelé gyorsitás/lassitás alatt!
cv3.23_inRAM		EQU	4A	; a (CV3 + CV23) összegének/különbségének másolata gyorsitáshoz az EEPROM-ból.
cv4.24_inRAM		EQU	49	; a (CV4 + CV24) összegének/különbségének másolata lassitáshoz az EEPROM-ból.
;
target_mV			EQU	48	; a mindenkori aktuális sebességlépéshez táblázott/kalkulált cél-mV-érték a 0.bankban.
Kpdff		  		EQU	47	; a CV50 (Kpff_PDFF) másolata
KP			  		EQU	46	; a CV51 (Kp_PDFF) másolata
KI			  		EQU	45	; a CV52 (Ki_PDFF) másolata
INTEGforPDFF		EQU	44	; a PDFF-szabályzás hibajel-integrátorának összegzõ-helye.
result_PWM			EQU 43	; a PDFF-szabályozás számára a "target_mV"-ból és az "ADRESH"-ból kalkulált motor-PWM értéke!
Vmin		  		EQU	42	; a CV2 (Vstart) másolata
Vmid		  		EQU	41	; a CV6 (Vmid) másolata
Vmax		  		EQU	40	; a CV5 (Vhigh) másolata
;--------------------------------
;################################	
;MORE BYTE-VARIABLES IN RAM---->CIMek + TIMEok + BEMF + F5-F8 bitek + Mozd.Vez. + egyéb?!!
;............................
Operative_adrLO		EQU	3F	; a éppen érvényes cimét tartalmazza a DECODER-nek vagy a CONSIST-nak! (CONSIST: ha 2db LOCO vontat együtt!!!)
Operative_adrHI 	EQU	3E	; a éppen érvényes cimét tartalmazza a DECODER-nek vagy a CONSIST-nak!
Decoder_adrLO 		EQU	3D	; a DECODER eredeti cimét(CV1/CV18) tartalmazza! Azért kell, mert EZT a CONSIST NEM irja át!!
Decoder_adrHI 		EQU	3C	; a DECODER eredeti cimét(==00/CV17) tartalmazza! Azért kell, mert EZT a CONSIST NEM irja át!!
;
pktTO_timer			EQU	3B	; az "operation_on_effects"-rutinban számlál felfelé ~1sec-onként!
TOtimer_preset		EQU	3A	; egy elérési határérték a fenti számlálóhoz. Letöltve az EEPROM-ból!!
SVCmode_timer		EQU	39	; az "accel.decel_speed.load_control"-rutinban számlál lefelé 4msec-onként!
;
INTx16_limit		EQU	38	; ezen "target_mV"-érték alatt 16-szorosára nõ a KI hatása! EEPROM-ban lévõ értékbõl(CV116) számitással kalkulálva!!
PROx16_limit		EQU	37	; ezen "target_mV"-érték alatt 16-szorosára nõ a KP hatása! EEPROM-ban lévõ értékbõl(CV117) számitással kalkulálva!!
;
xx_3x				EQU	36	;
xxx_3x				EQU	35	;
xxxx_3x				EQU	34	;
xxxxx_3x			EQU	33	;
xxxxxx_3x			EQU	32	;
;
XXX.SHT.Edir.E_BITs	EQU	31	; ha bit==1--> az a funkció(F5...F8) bekapcsolva(XXX-on/off, SHUTTLE-on/off, Dir.chg_@ENG, ENGring ctrl-on/off)!
actual_accel.decel_rate	EQU 30	; Mozdonyvezetõ-üzemmód esetén ez helyettesíti a "cv3.23_inRAM" és a "cv4.24_inRAM" változókat!
;--------------------------------
;################################	
;MORE BYTE-VARIABLES IN RAM---->SHUTTLE w/o magnet!!
;................................
status_forSHUTTLE	EQU	2F	; SHUTTLE-folyamat állapotjelzõje: 0-->VÁRAKOZÁS, 1-->FELGYORSULÁS, 2-->ÁLLANDÓ SEBESSÉG, 3-->LELASSULÁS.
new_speed_@SH		EQU	2E	; a beérkezett sebességparancsból(01...28) származtatott ÁLLANDÓ sebesség értéke(06-12-18) a SHUTTLE-FOLYAMAT számára.
SH_flags	  		EQU	2D	; különféle, az INGÁZÓ-üzemmóddal és a MOZDONYVEZETÕ-üzemmóddal kapcsolatos jelzõk helye!
;
timerHI_forSHT		EQU	2C	; ezek számolnak felfelé a SHUTTLE-folyamat mindenkori aktuális statusában, a TIMER-1 által biztosított 20msec-onként!
timerLO_forSHT		EQU	2B
limitHI_forSHT.act	EQU	2A	; a mindenkori aktuális statusban eddig az értékig számolnak felfelé a fenti számlálók!
limitLO_forSHT.act	EQU	29
limitHI_forSHT.EPRM	EQU	28	; a "limitHI/LO_forSHT.act" értékei alapvetõen ebbõl származnak az ÁLLANDÓ-SEB status számára.	Kitöltve az EEPROM-ból!
limitLO_forSHT.EPRM	EQU	27
TIMEcorr_forBWDdir	EQU	26	; a "limitHI/LO_forSHT.act" értékeit még ezzel is csökkenteni kell HÁTRA-irányú menet esetén.
;
acce.deceTIMER_@SH	EQU	25	; itt õrzõdik az EGY-LÉPÉS-IDÕ szorzója(*4msec), melyet a SHUTTLE indításakor kiszámítottunk!
acce.dece_cntr_@SH	EQU	24	; ez pedig a gyorsítás/lassítás alatt számol lefelé a fenti értékrõl 4msec-onként.
;
;
;	$23...$20 között még nem használt!!
;
;========================================
;........................................
;FLAGS in 0. BANK---->	
;........................................
;............................................
#define fails  	  			other_flags,7	; ha=1, akkor hiba fordult elõ!!!!
#define	cv6byt	  			other_flags,6	; CV-parancsnál 0-val jelzi, hogy 5 bájt hosszú parancs jött! (6 is lehet)
#define cvsame	  			other_flags,5	; CV-parancsnál 0-val jelzi, hogy sikeres a VERIFY. Illetve a sikeres WRITE-ot is!
#define	pos.negFLAG			other_flags,4	; egyes mûveleteknél/eljárásoknál az eredmény elõjelének ideiglenes tárolására!
#define last_bigger.smaller	other_flags,3	; a "calculate_target_mV"-rutinban az utolsó lépésnél jelzi az alulról/felülrõl megközelitést!
#define SlowFade_set@autDIT	other_flags,2	; ==1 jelzi: automatikus DITCH-LIGHT-STOP esetén az egyszeri SlowFade-ON/OFF-indítása már megtörtént!
#define autoDITCH_isACTIVE	other_flags,1	; ha ==1, akkor az automatikus DITCH-LIGHT éppen üzemben van(mert enabled és mozog a LOCO)!
#define NEEDtgt.mVreduction	other_flags,0	; ha ==1, akkor a "mV.256_tabla" RAM-ba töltése során KELL REDUKCIÓ(vagyis ha: CV114 < dec255)!! 
;............................................
#define LOCDIR_norm.revd	cv_29,0	; a LOCO forward/backward irányát és a lámpa-váltást szabályozza(0-->normal). Azonos hatású:"consist_dir"-bit!
#define FL_loc_sped.func	cv_29,1	; megadja, hogy a fõfényeket melyik parancs vezérli(0-->speed/dir, 1-->func-one)  
#define altPWRsource	  	cv_29,2	; enab/disab az Alternate Power Source Conversion-t(0--> disabled)
#define adv_acknoledge		cv_29,3	; enab/disab az Advanced Acknoledge/Bi-Directional Communication-t(0-->disabled) 
#define mV_from_spln.tabla	cv_29,4	; megadja, hogy a sebességeket meghatározó cél-feszültségeket honnan vegye(0-->min/mid/max, 1-->mV.256-tabla)
#define addr_CV1.adv		cv_29,5	; megadja, hogy 1-bájtos(by CV-1) vagy 2-bájtos(CV17/CV18) cimzés van érvényben(0-->1-bájtos, 1-->advanced)
#define NMRA_reserved_29	cv_29,6	; reserved bit
#define decoder_type		cv_29,7	; a DEKÓDER fajtáját mutatja(0-->Multifunction-Decoder, 1-->Accessory Decoder)
;....................................
#define enabBEMFcontrol		cv_49,0	; enab/disab a terhelés/sebesség-szabályozást(1-->enabled)
#define DCCin_whichRAILfrom	cv_49,1	; ha ==1, akkor a BAL kerékrõl veszi a DCC-szignált a dekóder! Ha ==0, akkor a JOBB kerékrõl veszi!...
DCCin_whichRAILfrom_mask	EQU	b'00000010'	; ...HARDVER által megszabott, TILOS átirni!!!!!!!!	Illetve átiródik, ha a CV29:0.bitje==1 !!!!
#define	enab_autoWAVIN_@BWD	cv_49,2	; ha ==1, akkor enab az automatikus INTEGETÉS HÁTRA-irányú mozgásnál(csak ha WAVING.OFF byDCC[F1] van!).(==1) 
#define ena.disa_autoDITCH	cv_49,3	; ha ==1, akkor enabled a DITCH-LIGHT automatikus bekapcsolása, ha a LOCO mozgásban van.(1-->enabled)
#define en_contactFAILtreat	cv_49,4 ; ha ==1, akkor enabled az érintkezési hiba miatti leállás utáni feléledéskor történõ GYORS LEKEZELÉS.(==1)
#define enab.disab_SHUTTLE	cv_49,5	; ha ==1, akkor enabled az INGA-JÁRAT üzemmód a LOCO számára. [0-->disabled]
#define enabBASIC_ack		cv_49,6	; enab/disab a Basic Acknoledge-t, vagyis a 6msec-os áramimpulzust(0-->disabled)
#define enab.disab_ENGmode	cv_49,7	; enab/disab Engineering-Control-Mode, vagyis a "mozdonyvezetõ üzemmód"-ot! (0-->disabled)
;............................................
#define	serviceMODE			decoderSTAT,0	; ha=1, akkor SZERVIZ-MÓDban vagyunk.
#define consist_active		decoderSTAT,1	; ha=1, akkor a dekóder CONSIST-módban van.
#define consist_dir			decoderSTAT,2	; relativ irány Consist-módban(0-->normál). A bit AZONOS jelentésû a CV29 "LOCDIR_norm_revd"-bitjével!!
#define cmd_forConsist_addr	decoderSTAT,3	; ha=1, a vett parancs ENNEK a LOCOnak a Consist(CV19)-cimére érkezett, NEM pedig a Dekóder(CV1)-cimre!
#define	actual_dir			decoderSTAT,4	; ha=1, akkor elõre-irány jött éppen az ÚJ parancsban.(PARANCS-szerinti VALÓDI irány, without NORM/REV!)
#define dir_changed			decoderSTAT,5	; ha=1, akkor irányt (is) kell váltani.			  
#define xx_STAT				decoderSTAT,6	;
#define	xxx_STAT			decoderSTAT,7	; 
;............................................
#define	MAIN_ON.OFFbyDCC	lampsSTAT,0	; 1-el jelzi, ha a vett DCC-parancs által BE van kapcsolva a 2db FÕLÁMPA(elsõk vagy hátsók)!
#define	xx_lampSTAT			lampsSTAT,1	;  
#define	xxx_lampSTAT		lampsSTAT,2	;  
#define real_RND_number		lampsSTAT,3	; ha =1--> akkor már egy tényleg-véletlen-kezdõérték került a "random"-ba!
#define GYRA_pointer_dirRHT	lampsSTAT,4	; ha=0, akkor éppen növekszik a GYRA_pointerRHT, ha=1, akkor pedig éppen csökken!
#define GYRA_pointer_dirLFT	lampsSTAT,5	; ha=0, akkor éppen növekszik a GYRA_pointerLFT, ha=1, akkor pedig éppen csökken! 
#define SlowFadeON_active	lampsSTAT,6	; 1-essel jelzi, hogy éppen tart az 1 sec-os lágy-BEkapcsolási folyamat a FÕLÁMPÁK számára!
#define SlowFadeOFF_active	lampsSTAT,7	; 1-essel jelzi, hogy éppen tart az 1 sec-os lágy-KIkapcsolási folyamat a FÕLÁMPÁK számára!
;
GYRAmain_period			equ	d'047'	; 48 * 4 * 4,004msec * 2== 1538 msec a GYRA fõ-periódusa!
;........................................ 
#define	xx_SH_flags			SH_flags,0	;  
#define	xxx_SH_flags		SH_flags,1	;  
#define	xxxx_SH_flags		SH_flags,2	;
#define	xxxxx_SH_flags		SH_flags,3	;
#define	SETforSHUTTLE_DONE?	SH_flags,4	; 1-el jelzi, hogy a SHUTTLE-MÓD alap-számításai/beállításai már megtörténtek annak bekapcsolásakor.
#define SHUTTLE_in_progres?	SH_flags,5	; 1-essel jelezzük, hogy éppen folyamatban van a SHUTTLE-üzemmód!!
#define	SHUTTLE_on.off_byF6	SH_flags,6	; 1-el jelzi, hogy az INGÁZÓ-ÜZEMMÓDot bekapcsoltuk!
#define	ENGmode_on.off_byF8	SH_flags,7	; a MOZDONYVEZETÕ-mód: az F8-funkció által AKTUÁLISAN-PILLANATNYILAG bekapva(=1)/kikapva(=0)!!
;........................................ 
; 
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;OTHER FLAGS---->
#define ZERO	STATUS,Z
#define CARY	STATUS,C
;÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷
;OTHER CONSTANTS---->																										
;
mV.256_tabla_inRAM		EQU	2050; ezen a folyamatos-RAM-cimen kezdõdik az ide EEPROM-ból áttöltött+redukált mV-táblázat==$00A0 cim az 1.bankban!!
half_value_forSEARCHING	EQU	d'16'	; mert ez az érték maradék nélkül osztható 2-vel sorozatosan(használva a "calculate_target_mV" rutinban)!!
FADEi.o_pwm_tabla_inRAM	EQU	20A0; ezen a folyamatos-RAM-cimen kezdõdik az ide FLASHPROM-ból átkalkulált FADE-táblázat==$0120 cim a 2.bankban!!
; 
overflow_value_forPWM	EQU 0xF0	; maximum ennyi kerülhet a result_PWM-be, vagyis a CCPR1L-be!! 
underflow_value_forPWM	EQU 0x00 
;
max_lamp_lumin 		EQU	0x3D	; --> max PWM-duty a teljes FÕLÁMPÁK-fényerõhöz(a totál maximum #3F lehetne)
;
;___________________________________________________________________________________
;MAKRÓkákok ---->
;......................................
MAKRO_101	macro rutin_on_0	; az 1.page-rõl segit meghivni a 0.page-en lévõ rutinokat!
		pagesel	page_00
			call	rutin_on_0
		pagesel	page_11
			endm
;......................................
;************************************************************************************
;PORT-BITS/BYTES---->
;............................
AN2				equ	RA2	; a motor BEMF-feszejének méréséhez.
;
motorPWMbank	equ	CCP1CON
motorPWMctrl	equ	CCP1CON
motorPWMduty	equ	CCPR1L
;
motorPINbank	equ	LATA
locoDIRbank		equ	LATA
lampsPINbank	equ	LATA
;
;
#define	RHTlampsPIN		LATA,LATA0	; 07.láb: by [*] ---> a JOBB-oldali LÁMPÁK-at meghajtó tranyókhoz, by softPWM!		+ ICSP-DAT is!
#define	LFTlampsPIN		LATA,LATA1	; 06.láb: by [*] ----> a BAL-oldali LÁMPÁK-at meghajtó tranyókhoz, by softPWM!		+ ICSP-CLK is!
#define motor_mV		PORTA,AN2	; 05.láb: a motorfeszej-mérés bemenete, mint az AN2(==RA2) analóg-csatorna bemenete!
#define DCCin	 		PORTA,RA3 	; 04.láb: itt jön be a DCC-jel digitálisan a JOBB-sinrõl, és ez a Vpp bevezetése is!!
#DEFINE	DCCin_port		PORTA 
#define MOTORpwmPIN		LATA,LATA4	; 03.láb: itt jön ki a motor-hajtó PWM-jel az RA4-en, mint P1B-kivezetés!
#define LOCOdirPIN		LATA,LATA5	; 02.láb: ez vezérli a LOCO irányát--> HI=elõre megy,	LO=hátra megy!
;
	;Vss=8.láb; Vdd=1.láb		
;
;:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
;
;
;§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§
;***********************************************************************************************************************************************
;~~~~~~~~~~~~~~~~~~~~~~~~~~>> PROGRAM -- START -- INNEN <<~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
;***********************************************************************************************************************************************
;
	ORG     0x0000       ; processor reset vector
		nop
	pagesel	page_00 
		goto	main_inic_@PowerOnRESET	; go to beginning of program
		nop
;
;""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""
;&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&
;________________________________________________________________________________________________________________________
    ORG      0x0004
page_INT	
;INTSTART--INTSTART--INTSTART--INTSTART--INTSTART--INTSTART--INTSTART--INTSTART--INTSTART--INTSTART--INTSTART--INTSTART--
;INTSTART--INTSTART--INTSTART--INTSTART--INTSTART--INTSTART--INTSTART--INTSTART--INTSTART--INTSTART--INTSTART--INTSTART--
;INTSTART--INTSTART--INTSTART--INTSTART--INTSTART--INTSTART--INTSTART--INTSTART--INTSTART--INTSTART--INTSTART--INTSTART--
;
; Ide a megszakitási esemény után 3/(4)*Tcy lappangási idõvel jut el! Tcy==0,25usec.
;	
	banksel	DCC_bank			; {4} ----> *Tcy telt már el ennek a végrehajtása után-ig!!															  														
		clrf	PCLATH			; {5}
		bcf		INTCON,TMR0IF	; (6)
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
		movlw	d'256' - (main_sampling_period * Fosc / 4)/prescaler_rate_TMR0 + d'10' +2	; (7) ---> 44usec - 2,5usec ===> ha már szinkronban vagyunk![44...44,25] #56
		btfss	in_syncron												; (8/9) átugrás, ha már szinkronozott	
		movlw	d'256' - (main_sampling_period * Fosc / 4)/(2*prescaler_rate_TMR0) + d'10' +2	; (9) ---> 22usec - 2,5usec ===> ha még nincs szinkronban![22...22,25] #ae
	banksel	INDF				; {10} 
		movwf	TMR0			; (11) TIMER-0 újraindul! [de 2*Tcy-ig még áll a TMR0] 
	banksel	DCC_bank
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
		btfsc	in_syncron		
		goto	already_inSYNCRON	; elugrás, ha már 44usec-os az IRQ: ekkor mindig léptetjük a számlálókat!!
;------------------------------------
		movlw	div_by2_inIRQ_mask	; 22usec-os IRQ esetén "div_by2_inIRQ"-bit által 2-vel osztunk--> és igy ekkor is 44usec-onként léptetjük!! 
		xorwf	flags_forDCC.ADC.PWR,f	; és kiforditjuk a "div_by2_inIRQ"-bitet
		btfss	div_by2_inIRQ		; "div_by2_inIRQ"-bit==1 esetén vannak csak léptetések a 22usec-os IRQ esetén!
		goto	continue_IRQ_@first22us	; ha a "div_by2_inIRQ"-bit==0, akkor kimaradnak a léptetések és a softPWM a 22usec-os IRQ esetén!
;----------------------------------------
already_inSYNCRON;-------------------	
		incf	main_cntr.4msec,f	;  ezt az "accel.decel_speed.load_control" rutin használja!!
				; az alábbi "BEMF_meas_period_cntr" alapján történik a motor leállitása, a ~2msec kivárása, a BEMF-mV mérése,...
				; ... és 256==000-nál a motor újrainditása: periódusa 15,1msec!!
		incf	BEMF_meas_period_cntr,f	; az alábbiakban minden 4db 44usec-os megszakitásban 3-at lépik a "BEMF_meas_period_cntr"... 
		decfsz	sec_BEMF_period_cntr,f	; ...és ezáltal tulajdonképpen 58,67usec-onként lépik a "BEMF_meas_period_cntr"!!!!...
		goto	continue_IRQ_@second22us
;----------------------------------------
		decf	BEMF_meas_period_cntr,f	; ...Igy a "BEMF_meas_period_cntr"-számláló belefér egy bájtba, és 255 után nullázódik! 
		bsf		sec_BEMF_period_cntr,2	; ---> "sec_BEMF_period_cntr" igy veszi fel újra az alapértékét==04!
;----------------------------------------
continue_IRQ_@second22us;----------------
;_________________________________________________________________________________________________________________________________
;**** ALÁBB A SOFT-PWM-es FÕLÁMPÁK-FÉNYERÕ(Jobb/Bal) PROGRAMRÉSZE KÖVETKEZIK, mely csak 44usec-onként fut le! ****
;===>> ideérve mindig a DCC-bankban vagyunk!!!!
;------------------------------------
SOFT_PWM_for_MAIN.Lamps
		movfw	RHTlumin_ACTUAL
		subwf	lumin_cntr,w		; W= f-w= CNTR - ACTUALrht
	banksel	lampsPINbank
		btfsc	CARY				; átugrás, ha: (CNTR < ACTUALrht) még!
;....................................
		bsf		RHTlampsPIN		; ÁMDE: (CNTR >= ACTUALrht)--> KIkapcsoljuk a JOBB-lámpát az RA0-on, ha elérte az RHT-AKTUÁL értéket a számláló!
;------------------------------------
	banksel	DCC_bank
		movfw	LFTlumin_ACTUAL
		subwf	lumin_cntr,w		; W= f-w= CNTR - ACTUALlft
	banksel	lampsPINbank
		btfsc	CARY				; átugrás, ha: (CNTR < ACTUALlft) még!
;....................................
		bsf		LFTlampsPIN		; ÁMDE: (CNTR >= ACTUALlft)--> KIkapcsoljuk a BAL-lámpát az RA1-en, ha elérte az LFT-AKTUÁL értéket a számláló!
;====================================
	banksel	DCC_bank
		incf	lumin_cntr,f		; itt léptetjük a számlálót!
		btfss	lumin_cntr,6		; elérte a számláló a dec64-et? Átugrás, ha már elérte.
		goto	continue_IRQ_belowLIMIT	; ==> még a számláló-limit(dec64) alatt vagyunk: folytatás ott!!
;****************************************---> 44usec*LIMIT(==64) = 2,816msec a valódi SOFT-PWM-periódusidõ, ami megfelel ~355 Hz-nek!!!!	
		clrf	lumin_cntr		; legelõször is: nullázzuk a számlálót, ha már elérte a LIMIT-et.
;....................................
		movf	RHTlumin_ACTUAL,f	; vajjon nulla a JOBB-aktuális fényerõ a vett KIKAP-parancs vagy a FADE-OFF vagy az EFFEKTEK által?
	banksel	lampsPINbank	
		btfss	ZERO				; átugrás, ha tényleg NULLA.
		bcf		RHTlampsPIN			; ÁMDE: nem-nulla--> ekkor ténylegesen BE/VISSZA-kapcsoljuk a JOBB-lámpát az RA0-on!
;....................................
	banksel	DCC_bank
		movf	LFTlumin_ACTUAL,f	; vajjon nulla a BAL-aktuális fényerõ a vett KIKAP-parancs vagy a FADE-OFF vagy az EFFEKTEK által?
	banksel	lampsPINbank	
		btfss	ZERO				; átugrás, ha tényleg NULLA.
		bcf		LFTlampsPIN			; ÁMDE: nem-nulla--> ekkor ténylegesen BE/VISSZA-kapcsoljuk a BAL-lámpát az RA1-en!
;::::::::::::::::::::::::::::::::::::
;****IDÁIG TARTOTT A SOFT-PWM-es FÕLÁMPÁK-FÉNYERÕ(jobb/bal) PROGRAMRÉSZE, mely maximum: 26*Tcy== 6,50 usec-ot vehet igénybe!!!!
;_________________________________________________________________________________________________________________________________
;
continue_IRQ_@first22us;iiiiiiiii
continue_IRQ_belowLIMIT;LLLLLLLLL
;================================
	banksel	INDF
		lslf	DCCin_port,w	; igy az RA3-bit(DCCin) feltolódik a "previous_level"-bit helyére(4.bit in "pkt.bit_RX_status")!!(in Sr-2/MZ-1420)
		;lsrf	DCCin_port,w	; igy az RA5-bit(DCCin) letolódik a "previous_level"-bit helyére(4.bit in "pkt.bit_RX_status")!!(in ANNA)
	banksel	DCC_bank
		xorwf	pkt.bit_RX_status,w	; összehasonlitás az elõzõ DCC-szinttel(a "previous_level"-bittel)!!
		btfsc	WREG,previous_level_bit	; DCC-jelszint megváltozott-e már? Átugrás, ha még azonos a jelszint!
		goto	different_level		; elugrás---> a DCC-jelszint közben már	megváltozott!!!!
;....................................
		btfss	IRQ_cntr_MSB		; A túl hosszú(>>100usec) félbiteknél sem számol 4/5-ön túl! Pl: 200usec-os félbitet enélkül nem veszi!!
		incf	pkt.bit_RX_status,f	; "IRQ_cntr"-számláló léptetése, ha még nem érte el a 4-et/5-öt.
									; Ide átlagosan 44 / 88 / 132 / 176 usec-onként jut el !!!!
		call	BEMF_measure.set_motorPWM_inIRQ
		retfie
;
;--------------------------------------------------------------------
;--------------------------------------------------------------------
different_level	; ---->>csak "different" esetén jön el ide!!!		; Ide átlagosan 44 / 66 / 88 usec-onként jut el !!!!				
	;banksel	DCC_bank	; ide ez felesleges!!!!		
		movlw	previous_level_mask
		xorwf	pkt.bit_RX_status,f	; ===> "previous_level"-bit MOST felveszi az éppen most vett ÚJ-bit értékét!!
;$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$
;====================================		
		movfw	packet_status
		brw
;
		goto	packet_start	; W==0---> abszolút start és hibák esetén: elsõ 1-es preamble-félbit keresése!
;packet_status==01, SYNC-bit==0, IRQ_cntr==001, --->INT_END. 
;
		goto	count_preamble	; W==1---> a preamble-biteket számlálja lefelé!
; ha közben 0-félbitet talál->GOTO packet_start. Ha még nincs meg mind a 24db->packet_status==01 marad, IRQ_cntr==001 --->INT_END.
; ha sikeresen leszámolta a 24db-ot->packet_status==02, IRQ_cntr==001, --->INT_END.
;
		goto	seeking_for_SYNCRONbit	; W==2---> min-db preamble vétele után az elsõ 0-félbitre vár (command-bájtok start)!
; 1-félbit esetén->packet_status==02 marad, IRQ_cntr==001, --->INT_END.
; 0-félbit esetén->packet_status==03 lesz, IRQ_cntr==001, --->INT_END.
;
		goto	checking_for_SYNCRONbit	; W==3---> az elsõ 0-félbit(szinkron-bit) vétele után jön el ide!
; ha most az elsõ 0-félbit után 1-es második-félbitet vesz->GOTO packet_start. 
; ha 0-ás a vett második-félbit->SYNC-bit==1, TMR0-át megnövel 22usec-al, RX_byte==01, packet_status==04, IRQ_cntr==001, --->INT_END.
;
		goto	get_first_half_bit		; W==4---> a szinron-bit vétele utáni bármelyik packet-bitek elsõ felének vétele után van itt!
; Innentõl(a packet-kezdõ teljes 0-bit vételétõl) már csak a teljes biteket vizsgálja!!
; packet_status==05, IRQ_cntr== 1-el növeli a 44usec miatt(de nem reseteli!), --->INT_END.
;
		goto	get_total_bit.make_bytes; W==5---> egy TELJES packet-bit vétele után van itt!
; beállitja a vett-bit-értékét->RX_bit==0/1, beépiti a bájtba->CALL Byte.Packet_assembler. Onnan visszatérve:...
; ...bájt-hiba esetén->GOTO packet_start. Ha minden OK a bájtban->packet_status==04 újra, IRQ_cntr==001, --->INT_END.
; ...ha viszont packet-vég-bitet vett, akkor megintcsak->GOTO packet_start.
;
;____________________________________________________________________________________________________________________________________
;
packet_start	; ===> abszolút és hibák utáni kezdet!!
		clrf	packet_status
		bcf		in_syncron		; alapból: még-nem-szinkronozott(IRQ=22usec) állapot van
		movlw	MIN_preamble_nr	
		movwf	preamble_cntr	; preamble-félbit db-számláló feltöltése
next_pkt_status.IRQ_cntr_start	
		incf	packet_status,f	; "packet_status" = 1/2/3/4 lesz. Az 5-ös értéket nem itt kapja meg.
IRQ_cntr_to_start	
		bcf		IRQ_cntr_MSB	; --->a 2./1./0.biteken lévõ számláló kell, hogy elérje a 4-et 0-bit esetén.
		bcf		IRQ_cntr_MidSB
		bsf		IRQ_cntr_LSB	; de most IRQ_cntr==001 értéket vesz fel alapból.
;......................................................
		retfie
;------------------------------------------------------
count_preamble	;===> preamble-bitek leszámlálása!!	
		btfsc	IRQ_cntr_MSB	; 0 or 1 a vett bit?
		goto	packet_start	; 0-ás fél-bit hibát jelent.
		decfsz	preamble_cntr,f	; leszámoljuk a preamble-biteket
		goto	IRQ_cntr_to_start	; még nincs meg a minimum.
		goto	next_pkt_status.IRQ_cntr_start
;------------------------------------------------------
seeking_for_SYNCRONbit	;===> preamblek utáni elsõ 0-ás félbit keresése/vétele!!	
		btfss	IRQ_cntr_MSB		; 0 or 1 a vett bit? . Átugrás, ha 0-ás a vett fél-bit.
		goto	IRQ_cntr_to_start	; 1-es félbit: simán további vétel, vagyis 0-ás félbit tovább-keresése.
		goto	next_pkt_status.IRQ_cntr_start	; hurrá: megjött az elsõ 0-ás félbit!
;------------------------------------------------------
checking_for_SYNCRONbit	;===> második szinron-félbit vétele után: félbit==0 vizsgálat, 44us-os IRQ beállitása, 8db-bit-számláló elõkészitése!!	
		btfss	IRQ_cntr_MSB	; 0 or 1 a vett bit?
		goto	packet_start	; HIBA: 1-es fél-bit jött a 0-ás fél-bit után az elsõ bájt kezdete elõtt.	
		movlw	(main_sampling_period * Fosc / 4)/(2*prescaler_rate_TMR0) - 2	; a TMR0-át ennyivel visszaállitjuk,...
	banksel	INDF																; ... hogy innentõl már a paket végéig 44usec legyen az IRQ!!
		subwf	TMR0,f			; F=f-w ===> TMR0_új= TMR0_most - (88-2)  ["2"-->mert 2 ciklusig még áll beirás után!]
	banksel	DCC_bank
;................................
		bsf		in_syncron		; jelzem, hogy beléptünk a szinkron módba, vagyis indul majd a parancs-bájtok-vétele!!
		movlw	LOW(addr_MSB_rx); innen indul a vett bájtok lerakása!
		movwf	FSR0L_shadow	; itt õrzöm egyelõre.
		clrf	XOR_check		; bájt-XOR-ok gyûjtõhelye.
		clrf	cmd_qty_rx_IRQ	; parancs-hossz SEGÉD-számláló nullázása.	
		bsf		pkt_first_byte	; "elsõ(CIM)-bájt lesz"-jelzése.
		bcf		byte_ready		; "még nincs egy komplett bájt"-jelzése.
		movlw	b'00000001'		; 0.bit==1--> ez lesz a 8db-bit-számláló is. Mert a kezdõ 0-bit már megvolt!
		movwf	RX_byte
		goto	next_pkt_status.IRQ_cntr_start
;------------------------------------------------------
get_first_half_bit	;===> a bájt-bitek és elválasztó-bitek elsõ félbitjének vétele után érkezik ide!!    
; Ekkor már szinkronizált állapotban van, és igy az IRQ 44usec-onként történik meg! Innentõl csak az egész-biteket méri az IRQ_cntr-számláló!
; Amikor elhagyja a "checking_for_SYNCRONbit"-et, akkor IRQ_cntr=1 alapból, majd...
; ...az elsõ 44usec után az IRQ-ban még mindenképpen azonosnak találja, igy IRQ_cntr=2 lesz! A továbbiakban:
; 1-es bit esetén: amikor 88usec-nál bejön az IRQ-ba, és már nem-azonosnak találja, akkor idejõve itt IRQ_cntr=3 lesz belõle!!
; 0-ás bit esetén: amikor 88usec-nál bejön az IRQ-ba, még mindig azonosnak találja, és igy ezért ott IRQ_cntr=3 lesz! Majd...
;	...amikor 132usec-nál bejön az IRQ-ba, és már nem-azonosnak találja, akkor idejõve itt IRQ_cntr=4 lesz belõle!!
		incf    packet_status,f         ; rááll a "get_total_bit.make_bytes"-ra: a bit bájtba épitésére.
		incf    pkt.bit_RX_status,f     ; 1-et hozzá kell adnia, hogy 0-ás bit esetén biztosan elérje a 4-et az "IRQ_cntr" !!		
		call	BEMF_measure.set_motorPWM_inIRQ
		retfie
;------------------------------------------------------
get_total_bit.make_bytes	;===> második félbit vétele történt meg: itt épitjük be a vett bitet a bájtba	
		call	BEMF_measure.set_motorPWM_inIRQ
		bcf		RX_bit			; elõzetesen: 0-bitet vettünk.
		btfss	IRQ_cntr_MSB	; átugrás, ha IRQ_cntr>=4, mert akkor a hosszú(>=88usec) bitidõ miatt a vett bit==0!	
		bsf		RX_bit			; a vett bit==1!
		movfw	FSR0L_shadow	; az itt õrzött mutatót elõveszem...
		movwf	FSR0L			; ...és betöltöm ebbe,...
		clrf	FSR0H			; ...ezt pedig nullázom, hogy TÉNYLEG A MEGFELELÕ HELYRE($00DF-$00E0...$00E5) RAKJA LE A PARANCS-BÁJTOKAT!!!!
		call	Byte.Packet_assembler	; vett bit beépitése a bájtba!!
;................................					
		brw						; "RETLW xx"-el jön vissza ide.
		goto	packet_start	; RETLW==00 HIBA esetén(és érvényes TELJES-PAKET vétele után)---> tökelölrõl!					
		movfw	FSR0L			; RETLW==01----> 1/0-bit beépités után, és bájt-szeparátor 0-bit után idejut!!
		movwf	FSR0L_shadow	; a bájtlerakás-mutatót itt õrzöm a következõ megszakitás számára a fõprogram futása alatt.
		decf	packet_status,f	; "packet_status"==4---> visszaáll a "get_first_half_bit"-re.
		goto	IRQ_cntr_to_start	; "IRQ_cntr"==01-re áll vissza + RETFIE.	
;
;1-es bit vétele után(58usec) az "IRQ_cntr"-bitekben 2 vagy 3 gyûlik össze!! (66usec-nál már leginkább 3!)
;0-ás bit vétele után(100usec) az "IRQ_cntr"-bitekben 4 vagy 5 gyûlik össze!! 
;
;ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß	
;-------------------------------------------------------------------
;----------------szubrutins in interrupt----------------------------
;-------------------------------------------------------------------				
;PPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPP
Byte.Packet_assembler;..........>>>>>>>> BYTE/PACKET ÖSSZEÁLLITÓ szubrutin <<<<<<<<<<<<<<<<
		lslf	pkt.bit_RX_status,w	; vett-BIT (rx_bit) kitolása CARY-be (elsõnek a 7. bit jött!)
		btfsc	byte_ready	; átugrás, ha még nem volt kész a bájt.
		goto	BYTEsepar.PKTend_bit_received	; bájt már készen volt, ez tehát csak egy bájt-elválasztó/packet-vég bit lehet!!
byte_creator;--------------------------------
		rlf		RX_byte,f		; vett-BIT betolása CARY-bõl a gyûjtõbájt (RX_byte) 0. helyére! Egyúttal a bit-számláló 0/1 a CARY-be kerül!	
		btfss	CARY			; 8db RLF után a kezdeti 1-bit CARY-be kerül==> átugrás,ha összegyûlt a 8db bit.
		retlw	01		; még nincs meg a 8db bit, ezért újabb bitre várunk!!!!----> goto INT_END.
;................................
		bsf		byte_ready		; ezzel jelezzük, hogy összegyûlt egy komplett bájt.
		movfw	RX_byte			; vett bájtot a W-be, és...
		xorwf	XOR_check,f		; ...XOR-ba hozzuk az elõzõ bájtok XOR-jaival. W-ben még megmarad a vett bájt!	
		btfss	pkt_first_byte	; ez az elsõ vett bájt a packeton belül? (vagyis ez egy CIM-bájt/CIM-MSB-bájt?). Átugrás, ha CIM-bájt.
		goto	not_address_byte	; elugrás: ez már nem az elsõ bájt a packetban! W-ben még benne van a vett bájt!
;................................
		bcf		pkt_first_byte	; jelzés, hogy a további bájtok már NEM CIM-bájtok lesznek(vagy CIM-LSB lesz).
		addlw	00ff-00e7		; ----> ideérkezéskor W-ben még mindig az "RX_byte" van!!!
		addlw	00e7-00c0+0001
		btfsc	CARY			; ez egy ügyes tartományon-belüli-vizsgálat volt: vajjon CIM-MSB= #C0...#E7(including)? Átugrás, ha kivül van.
		goto	two_bytes_addressing; tartományon belül van, tehát ez egy kétbájtos/14-bites extended address cimzési mód: 11MMMMMM LLLLLLLL!!
one_byte_addressing;.............
		clrf	addr_MSB_rx		; egybájtos cimzés esetén(vagy tartományon kivül-esésnél) a CIM-MSB-bájtot nullázzuk...
		incf	FSR0L,f			; ...és a bájt-lerakás-mutatót is továbbléptetjük az "addr_rx"-re.
;--------------------------------
not_address_byte
two_bytes_addressing
		incf	cmd_qty_rx_IRQ,f	; és a bájt-darabszám(parancshossz) SEGÉD-számlálója is lépik (pl.6db vett bájt vétele után értéke==06 lesz).
		movlw	max_cmd_length+1	; ==07.  Kétbájtos cim esetén sem lehet több a packet-hossz összesen 6 bájtnál!!!!
		subwf	cmd_qty_rx_IRQ,w	; W=f-w = cmd_qty_rx_IRQ - max_cmd_length+1 ==> elértük a megengedett maximális parancshosszat? (6db)
		btfsc	CARY			; átugrás, ha még nem a 7. bájt.
		retlw	00		; HIBA: ez már a hetedik bájt volt/lenne, viszont MÉG NEM JÖTT packet-vég jel!!-->goto PACKET_START.	
;................................
		bcf		packet_ready	; most pakolná le az elsõ bájtot--> a teljes lepakolás idejére letiltjuk az "ident-csekk+átpakolást"! Mert...	
	;btfsc	pkt_room_free	; ...különben ELHÜLYÜLÉS/ELSZÁLLÁS foroghatik fenn!! De igy veszi a legeslegutolsó parancsot is!! ÁMHA:...
	;retlw	00	; ...problémát tapasztalunk, akkor a fenti egy sor helyett ez a két sor segiteni fog!! De akkor átpakolásig nem vesz parancsot!!	
		movfw	RX_byte			; vett bájtot a W-be, és...
		movwf	INDF0			; ...végre lerakjuk az õ helyére!!
		incf	FSR0L,f			; bájt-lerakás-mutatót továbbléptetjük.
		movlw	b'00000001'		; és újracsak ez lesz a 8db-bit-mutató is.
		movwf	RX_byte
		retlw	01		; ez még csak legfeljebb a 6. bájt volt => jöhet még bájt/illetve a packet-záró 1-es bit!----> goto INT_END.
;::::::::::::::::::::::::::::::::				
BYTEsepar.PKTend_bit_received
		bcf		byte_ready		; törlöm a jelzõt újabb bájt vétele elõtt.
		btfss	CARY			; vajjon bájt-elválasztó(0) vagy packet-vég-jelzõ(1) bit lett most véve? Átugrás, ha packet-vég-jelzõ.
		retlw	01		; ez csak egy bájt-elválasztó bit volt, tehát nyomás a következõ bájt elsõ bitjének vételéhez!!----> goto INT_END.		
;--------------------------------
packet_end_bit_received
		movf	XOR_check,f		; XOR-szumma ellenõrzése: nulla lett?
		btfss	ZERO
		retlw	00		; HIBA: miután az utolsóként vett bájttal(error-detection bájt) XOR-ozva nem nulla lett az eredmány!!-->goto PACKET_START.
;................................
		movlw	min_cmd_length	; ==03
		movf	addr_MSB_rx,f	; nulla van itten?
		btfss	ZERO			; átugrás ha nulla, mert akkor csak 1-bájtos volt a cimzés---> minimum-hossz==03 kell.
		addlw	01				; ==04 lett, mert 2-bájtos cimzésnél ez a minimális packet-hossz.
		subwf	cmd_qty_rx_IRQ,w; W=f-w = cmd_qty_rx_IRQ - min_cmd_length(+0/1) ==> megvan legalább a szükséges minimális parancshossz? (3/4db)
		btfss	CARY			; átugrás, ha megvan---> packet-hossz >= 03/04!
		retlw	00		; HIBA: nincs meg a minimális parancs-hossz!!-->goto PACKET_START.
;................................
		movfw	cmd_qty_rx_IRQ	; mivel mejött a teljes paket, most már a vétel idejére létesitett segédszámlálót...
		movwf	cmd_qty_rx		; ...áttölthetem az "ident-csekk+átpakolás"-hoz és a parancs-feldolgozásokhoz használt számlálóba!! 
		bsf		packet_ready	; fõprogram számára ez jelzi, hogy jött érvényes új packet--->lehet átmásolni!!Nullázva: "identity+refill"-ben!!
		retlw	00		; EZ VISZONT NEM HIBA: de mindent elölrõl kezdünk egy érvényes packet vétele után!!!----->goto PACKET_START.

;PPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPP
;_____________________________________________________________________________________
;___________________________________________________ Ide átlagosan 22usec-ként, illetve 44usec-onként jut el!!
;___________________________________________________ Ez leggyakrabban(a 000...215 tartományban) 7usec-ig tart!!
;_____________________________________________________________________________________	
BEMF_measure.set_motorPWM_inIRQ	; FIGYELEM!! A "BEMF_meas_period_cntr" 58,67usec-onként lépik egyet!!!! 	
;
		btfss	enabBEMFctrl.1	; EMF-szabályozás engedélyezett? Átugrás, ha sebesség/terhelés-szabályozás engedélyezve van!
		goto	BEMFctrl_disabled
;................................	
		movfw	target_mV.1 
		subwf	target_mV_CUTOFF_limit,w	; W= f-w= target_mV_CUTOFF_limit - target_mV.1 
		btfss	CARY			; EMF-kikapcsolási határ felett vagyunk? Nagyobb sebességeken pl. az emelkedõ lassitó hatását érzékeltetné!!
		goto	over_EMFcutoff	; IGEN! mert ekkor : target_mV.1 > spd.ld_ctrl_cutoff(most pl:CV10==255)
;................................
		movlw	motor_STOP_time_preset	; ==dec 215: motor-kikap period indulhat?
		subwf	BEMF_meas_period_cntr,w	; W= f-w= BEMF_meas_period_cntr - 215
		btfss	CARY	; átugrás, ha: BEMF_meas_period_cntr >= 215----> innentõl indul a motor kikapcsolása, és a kikap-zavarok lecsillapodása!!
		goto	motor_ON; még nem érte el a dec215-öt. Ekkor, pl.a "BEMF_meas_period_cntr" átfordulásakor 000-ra: visszakapcsoljuk a motort!!!!
;............................
; ide akkor jut elõször, ha elérte a 215-öt! A 000-tól(a motor újra-bekapcsolásától) eddig eltelt idõ---> 12,61msec.
 		movlw	BEMF_meas_time_preset	; ==dec 250: mintavételi-idõ elérve?
		subwf	BEMF_meas_period_cntr,w	; W= f-w= BEMF_meas_period_cntr - 250
		btfsc	CARY		; átugrás, ha: BEMF_meas_period_cntr >= 215 és/de BEMF_meas_period_cntr < 250
		btfsc	ADC_forbid 	; itt már BEMF_meas_period_cntr >= 250:átugrás, ha még nem volt mérés ebben a 15,1ms-os ciklusban-->BEMF-mV mérés indul!!	
		goto	motor_OFF	; innentõl: ===> motor kikapcsolva. A BEMF_meas_period_cntr >= 215...256==000 közötti idõre---> 2,05+0,35msec(16%)
;............................ 
; ide akkor jut el, ha elérte a 250-et! A 215-tõl(a motor kikapcsolásától) eddig eltelt idõ---> 2,05msec. 
		bsf		start_ADC_conversion; Start A/D conversion----> ide ~15,1 msec-onként jut el!! És ekkor a motor már 2,05msec óta kikapcsolva!!
		bsf		ADC_started			; jelzés, hogy elinditottunk egy BEMF-mV mérést!!
		bsf		ADC_forbid			; jelzés, hogy CSAK ~15,1msec-onként legyen egy mérés!
		goto	motor_OFF			; ez helyett RETURN lehetne, mert már úgyis áll. Vagy nem??
;....................................
BEMFctrl_disabled
over_EMFcutoff
motor_ON	
		bcf		ADC_forbid			; lejárt a 000...256(~15,1msec) periódus: lehet majd újra BEMF-mérés. MÁSHOL NINCS IS nullázva ez a jelzõ!
		btfss	motor_byHFpwm		; HF-PWM van beállitva?
		goto	motor_byLOfreq_pwm	; NEM-HF---> Goto LF-PWM
;....................................
		movfw	flags_forPWMmode
		andlw	change_toLOWfreq_mask	; ---> b'00011111' most.
		subwf	target_mV.1,w		; W= f-w= target_mV.1 - (LOW_PWM_thr)  --->jelenlegi-mV > LF/HF átmeneti pont?
		btfss	CARY				; átugrás, target_mV.1 >= 00000...11111. Aholis target_mV.1=1...255 és CHGto_lowPWM_thr=00...1F. Jelenleg==00!! 
		goto	motor_byLOfreq_pwm	; --> ha alatta vagyunk!
;====================================
; Ide NAGYON SÛRÛN eljut a "BEMF_meas_period_cntr"-számláló 000...215 közötti tartományában: ~22usec-onként illetve ~44usec-onként!
; Azután akkor jut ide újra, ha a 255 elérése után átfordul 000-ra! A 250-tõl(a BEMF-mV-mérés megkezdésétõl) eddig eltelt idõ---> 0,53msec.
	banksel	INDF	
		movfw	result_PWM			
	banksel	motorPWMbank
		movwf	motorPWMduty	; újra(BEMF_meas_period_cntr==00) bekap/még mindig bekap a motort!!(a következõ PWM-periódustól érvényesül)!
	banksel	DCC_bank			
		return
;--------------------------------
motor_byLOfreq_pwm
	banksel	INDF	
		movfw	result_PWM
	banksel	DCC_bank
		subwf	BEMF_meas_period_cntr,w	; W= f-w= BEMF_meas_period_cntr - result_PWM 
		btfss	CARY					; átugrás, ha: BEMF_meas_period_cntr >= result_PWM	---> igy nagyobb "result_PWM"-nél tovább tart...
		goto	motor_FULL_@LOfreq_pwm	; ...mig a "BEMF_meas_period_cntr" eléri ezt az értéket, igy tovább van #"motorPWM_@LOfreqPWM"...
;--------------------------------		; ... a "motorPWMduty"-ban!!!!
;--------------------------------
motor_OFF
	banksel	motorPWMbank	
		clrf	motorPWMduty	; motor kikapcsolva.
	banksel	DCC_bank		
		return
;--------------------------------
motor_FULL_@LOfreq_pwm	
		movfw	motorPWM_@LOfreqPWM	; motor a CV115-ben IDE beállított maximális gázzal.
	banksel	motorPWMbank
		movwf	motorPWMduty			
	banksel	DCC_bank
		return
;
;------------------------------------------------------------------------------------
;INTEND--INTEND--INTEND--INTEND--INTEND--INTEND--INTEND--INTEND--INTEND--INTEND--INTEND--INTEND--INTEND--INTEND--INTEND--
;INTEND--INTEND--INTEND--INTEND--INTEND--INTEND--INTEND--INTEND--INTEND--INTEND--INTEND--INTEND--INTEND--INTEND--INTEND--
;INTEND--INTEND--INTEND--INTEND--INTEND--INTEND--INTEND--INTEND--INTEND--INTEND--INTEND--INTEND--INTEND--INTEND--INTEND--
;
;
;
;ÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐ
;ÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐ
	ORG 0x0100	; a 0. program-memória lap: INIC-cel kezdünk!!!!!!!! 
page_00	; ------- GOTO/CALL-hivatkozás erre a lap-névre történhet!
;
main_inic_@PowerOnRESET
	banksel	BAUDCON
		bcf		SPBRG,7		; "POWER-ON-ból-jövünk" illetve "ELSÕ-IDLE-lesz" jelzése.
;::::::::::::::::::::::::::::
;____________________________
main_inic_@softRESET
;
	banksel	INDF	
	pagesel	page_11	; a FÕ INIC-ek az 1. program-memória lapon vannak($0800...).
		call	total_inic
	pagesel	page_00	; visszatérünk erre az induló-lapra.
;--------------------------------
;
;................................
	banksel	SSP_bank
		bcf		SSP1CON1,WCOL
		bcf		SSP1CON1,SSPOV	; biztonságból töröljük ezeket.	
;		bsf		SSP1CON1,SSPEN	; ...és ekkor MÁR ENGEDÉLYEZZÜK az SSP-modult!		 		
;................................
	banksel	PIE1
		bcf		PIE1,SSP1IE		; NEM engedélyezzük az SSP-megszakitást(ha SSP1BUF tele van)!
		bcf		PIE1,TMR1IE		; és NEM engedélyezzük a TIMER-1 megszakitását sem!
		bcf		PIE1,TMR1GIE	; valamint a TIMER-1 GATE-megszakítást sem!
		bcf		PIE2,C1IE		; tiltjuk a C1-komparátor megszakítását is!
	banksel	INDF
		bcf		INTCON,PEIE		; NEM engedélyezzük az ALL-PERIFÉRIA(fõleg: SSP és TMR1) megszakitást!
		bcf		PIR1,SSP1IF		; 1.SSP-megszakitás-jelzés törölve!
		bcf		PIR1,TMR1IF		; TIMER-1 megszakitás-jelzés törölve!
;................................
;
;$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$
		btfss	en_contactFAILtreat
		goto	NO_contactFAILtreatment
;********************************		
		movlw	LOW(EPROMadres_for_contactFAIL)
		call	eedatread_one	; kiolvassuk az aktuális 3 adat(amivel a LOCO rendelkezett az érintkezés megszakadásakor) tárolási címét W-be,...
		call	eedatread_one	; ...ahonnan pedig elõszöris kiolvassuk W-be az akkori sebességet és haladási irányt,...
		movwf	spd.dir_cmd
		call	eedatread_many	; ...majd az akkori lámpa- és FX-állapotokat,...
		movwf	cmd1			; ...elõször ide, hogy az INIC-ben beállított "FL.FX-kikapva" érvényes maradjon a "changed_FL.FX"-képzésére...
		call	eedatread_many	; ...végül pedig az EFFEKT-ek akkori be/ki-kapcsoltsági helyzetét...
		movwf	effect_BITs		; ...elõször ide.
;::::::::::::::::::::::::::::::::
;::::::::::::::::::::::::::::::::
setting_old_SPEED.DIR:		
		btfsc	spd.dir_cmd,6	; átugrás, ha az akkori irány HÁTRA volt.
		goto	cont_byFWD.dir	; ELÕRE-irány volt: ezt viszont már az INIC-ben beállítottuk!
;................................
		bcf		actual_dir		; ámde mégis: HÁTRA-irány jött...
		call	change_dir_forBACKWARD_byHARDVER; ...amit itt hardveresen is beállítunk!
cont_byFWD.dir;..................
		movfw	spd.dir_cmd
		andlw	b'00011100'		; az 1. sebességlépéstõl megjelenõ sebesség-bitek kimaszkolása.
 		btfss	ZERO			; átugrás, ha ezek a bitek nullák, tehát STOP-parancs volt érvényben kikapcsoláskor vagy kontakthiba esetén!
		goto	speed_was.notZERO_@contactFAIL
;--------------------------------
speed_wentZERO_@contactFAIL;-----
		call	normal_stop		; ÁMDE: STOP-parancs volt érvényben a kontakt-hiba fellépésekor--> STOP-rutin meghívása!!!!
		goto	setting_old_FL.FX
;--------------------------------
speed_was.notZERO_@contactFAIL	; ÁMDE: nem-STOP-parancs volt érvényben kikapcsoláskor vagy a kontakt-hiba fellépésekor!!!!
		bcf		dir_changed		; törölni az alábbi rutinhívás miatt: hogy az ottani irány-váltást kihagyja.
		call	ENTERfromCONTACTerr_TREATspd.dir; az elõhívott eredeti(a kontakt-hibai) sebesség-parancs lekezelése!!!!
	banksel	BAUDCON
		bsf		SPBRG,7		; JELZÉS: sebességben lévõ LOCO esetén bekövetkezett kontakt-hibánál ne töltsön idõt a 3 bejelentkezési villantással!!
	banksel	INDF
		goto	setting_old_FL.FX
;::::::::::::::::::::::::::::::::
;::::::::::::::::::::::::::::::::
setting_old_FL.FX:
		movfw	cmd1			; az õrzöttet elõvesszük mert a FUNCTION-ONE kezelõ rutinja használja a CMD.1-et is, és elõször...
		xorwf	changed_FL.FX,f	; ...képezzük az eltérést az INIC-beli kikapcsolt állapottal a FUNCTION-ONE kezelõ rutinja számára, majd...
		movwf	FL.FX_cmd		; ...ide is betöltjük a majdani NORMÁLISAN vett parancsokkal történõ összehasonlítás céljára.	
		call	ENTERfromCONTACTerr_TREAT_FL.FXs; az elõhívott eredeti(a kontakt-hibai) FL.FX-parancs lekezelése!!!!
		goto	setting_old_effectBITs
;::::::::::::::::::::::::::::::::
;::::::::::::::::::::::::::::::::
setting_old_effectBITs:
		movlw	b'00001111'		; a BIT-sorrend felcserélésének elõkészítéseként:
		andwf	F5_F12_cmd,f	; "F5_F12_cmd"-ben most: régi(jelenlegi) F8...F5 bitek(alsó) változatlanok, F12...F9 bitek(felsõ) nullázódnak.
		btfsc	effect_BITs,7	; BITCSERÉK: mivel a bitek fordított sorrendben vannak az "effect_BITs"-ben és az "F5_F12_cmd" felsõ 4 bitjeiben!
		bsf		F5_F12_cmd,4
		btfsc	effect_BITs,6
		bsf		F5_F12_cmd,5
		btfsc	effect_BITs,5
		bsf		F5_F12_cmd,6
		btfsc	effect_BITs,4
		bsf		F5_F12_cmd,7
;********************************
NO_contactFAILtreatment;*********										
;$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$
;
;................................
	banksel	INDF		
		clrf	TMR0			; TIMER-0 nullázása
		bcf		t0ovr			; túlcsordulás-jelzés törlése
		bsf		INTCON,TMR0IE	; TIMER-0 tényleges interrupt engedélyezése!
		bsf		INTCON,GIE		; GENERÁL-interrupt enabled--> innentõl ÉL az összes engedélyezett(MOST: TIMER-0) megszakitás!!!!
		nop		; idáig eljutva ~3,2msec telt el!!!!

;
;prprprprprprprprprprprprprprprprprprpprprprprprprprprprprprprprprprprprprpprprprprprprprprprprprprprprprprprprpPRÓBA
FÕPROGRAM_ELÕTTI_HELY____
____A_KÜLÖNFÉLE_KIPRÓBÁLÁSOKRA

	ifndef	PROGRAMMER
		nop


		nop

	endif



;prprprprprprprprprprprprprprprprprprpprprprprprprprprprprprprprprprprprprpprprprprprprprprprprprprprprprprprprpPRÓBA
;
;		
;-========================================================================================================================================
;ÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐ
;--"""""""""""""""""--- innen a FÕPROGRAM ----""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""
;!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
;"""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""	
;
main_program
	banksel	INDF
		nop
		call accel.decel_speed.load_control	; sebesség/terhelés-szabályozás illetve lassitás/gyorsitás kezelése!!
		nop									; ide rendszeresen ~45 usec-onként jut el, ha nem vesz parancsot!!!!
	pagesel	page_11					; az alábbi rutin az 1. lapon fut.
		call	if_need_SHUTTLE?	; ide rendszeresen ~32...66 usec-onként jut el, pl. SPEED.DIR vagy FL.FX parancs esetén!!!!
 	pagesel	page_00					; visszatérés erre a lapra.
		nop
	banksel	DCC_bank	; Elõször idejutva is csak ~3,5msec telt el az indulástól!!!!
		btfsc	packet_ready		; vajjon összeállt már egy ÚJ/RÉGI érvényes-teljes packet? Átugrás, ha még nem! 
		call	packet_execution	; különben: AZONOSSÁG-VIZSGÁLAT,  és nem-azonos esetén pedig ÁTTÖLTÉSEK és VÉGREHAJTÁS !! ELÕSZÖR idejutva...
		nop							; ...BROADCAST-RESET vételével--->~14,4msec telt el!!!! AZTÁN már ~7,2msec-onként!!
	banksel	INDF
		movfw	TOtimer_preset		; a CV11-bõl lehozott érték. Jelenleg==00.
		btfsc	ZERO				; átugrás, ha nem nulla.
		goto	permanent_tasks		; nulla esetén nincs lejárt-timeout-vizsgálat!
		subwf	pktTO_timer,w		; W=f-w= pktTO_timer - TOtimer_preset
		btfss	CARY				; lejárt?
		goto	permanent_tasks		; tovább, ha még nem járt le---> pktTO_timer < TOtimer_preset
		goto	emSTOP_by_pktTO		; LEJÁRT: ekkor azonnal EMERGENCY-STOP szükséges, mert elvesztette az irányitó DCC-szignált!!!!!!!!
permanent_tasks;------------------ezek a tényleges legfontosabb állandó teendõk-----------
		nop	
		nop			; ide TOVÁBBI PERMANENT-TASKS feladatok jöhetnek !!!!!	
		nop
		goto	main_program
;
;
;@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@
;ooooooooooooooooooooooooooooooooooooooooooooooooooooooooooooooooooooooooooooooooooooooooooooooo
;&&&&&&&&&&&&&&&&&&&&&&&&&&&&&& FÕ-program vége &&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&
;***********************************************************************************************
;
;
;
;
;FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF
;>>>>>>>>>>>>>>>>>>>>>>>>>> fõprogram EGYÉB SZUBRUTINjai <<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<
;SSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSS
;
;¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤ Multiply_8x8 ¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤
;----------------------------------------------------------------------------------
; ===> szorzandó in [multLSB], szorzó in [W]; eredmény in [multMSB:multLSB] 
multiply_8x8
		clrf	cntr_cv
		bsf		cntr_cv,3	; ==08, a számláló----> más regiszter??????????????
		clrf	multMSB
loop_multi;..................	
		rrf		multLSB,f
		btfsc	CARY
		addwf	multMSB,f
		rrf		multMSB,f
		decfsz	cntr_cv,f
		goto 	loop_multi
;............................
		rrf		multLSB,f	; mégegy rotate kell a helyes eredményhez!
		return

;¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤
;
;ßßßßßßßßßßßßßßßßßß Divider_16by8 ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
;----------------------------------------------------------------------------------
; ===> osztandó in [divendMSB:divendLSB]; osztó in [W]; eredmény in [divendLSB] illetve in [W]; maradék in [divendMSB]
divide_16by8 
		clrf	cntr_cv
		bsf		cntr_cv,3		; ==08, a számláló----> más regiszter??????????????
loop_divide;.....................
		lslf	divendLSB,f	
		rlf		divendMSB,f		; osztandó szorzása kettõvel.
		btfsc	CARY
		goto	subtract_bit_1	; ha a szorzás után C=1, vagyis most már a parciális-divendMSB > divider,... 
								; ...akkor kivonás majd az eredmény-bit 1-be állitása következhet.
		subwf	divendMSB,f		; ha nem, akkor is elõször: a parciális osztandó elõállítása kivonással.
		btfsc	CARY
		goto	bit_1			; ha C=1, vagyis parciális-divendMSB > divider, a hányados következõ bitjébe 1-et írunk!
		addwf	divendMSB,f		; ha C=0, akkor vissza kell csinálni a kivonást és...
		goto	no_subtract		; ...át kell ugrani a hányados következõ bitjének 1-be állítását!
subtract_bit_1
		subwf	divendMSB,f		; a parciális osztandó elõállítása kivonással, majd...
bit_1	bsf		divendLSB,0		; ...a hányados soron következõ bitjét '1'-be állítjuk
no_subtract
		decfsz	cntr_cv,f		; újabb iteráció, amigcsak "cntr_cv" > 0
		goto	loop_divide
;................................
		movfw	divendLSB		; eredmény felvétele W-be!!
		return

;ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
;
;___________________________________________________________________________________
;äääääääääääääääääääääääääääääääääääääääääääääääääääääääääääääääääääääääääääääääääää
;///////// SZUBRUTIN: jelenlegi és épp-most jött parancs AZONOSSÁGÁT vizsgálja /////
;___________________________________________________________________________________
identity_check_and_refill	
	banksel	DCC_bank
		movlw	HIGH(DCC_bank)
		movwf	FSR0H
		movlw	LOW(addr_MSB_rx); alapérték az FSR0 számára: mindig innen hasonlitunk!!                 
		movwf	FSR0L				
		bsf		equal_rx		; elõzetes feltételezés: AZONOS lesz.
		movfw	cmd_qty_rx		; a TELJES vett bájt-darabszám, a CHECK-bájttal együtt.
		xorwf	cmd_qty_old,f	; a parancshosszat is ajánlatos összehasonlitani!
		movwf	cmd_qty_old		; és azonnal felülirja az ÚJ (vagy akár a régi) parancshosszal!
		btfss	ZERO		; ugrás, ha AZONOSAK a parancshosszak!
		bcf		equal_rx		; jelzés hogy már a parancshossz SEM AZONOS => ÚJFAJTA parancs érkezett !!
		movwf	DCCbank_cntr	; az ÚJ parancshosszat a számlálóba.
		movf	addr_MSB_rx,f	; 2-bájtos a cimzés a most vett packetban? (ezt az IRQ-vétel már nullázta, ha 1-bájtos a cimzés!)
		btfss	ZERO		; átugrás 1-bájtos cimzésnél. Itt hasonlitjuk: cimMSB+cimLSB+parancsbájtok, de ez igy most azonos a "cmd_qty_rx"-el!!
		decf	DCCbank_cntr,f	; 2-bájtos cimzésnél is: cimMSB+cimLSB+parancsbájtok, de ekkor ez "cmd_qty_rx -1" lesz!!
more_compare
		moviw	0[INDF0]	; elõször az "addr_MSB_rx"-re (az épp most jött CIM-MSB-bájtra == $DF) mutat.
		addfsr	FSR0,addr_old - addr_rx	; elõrelépünk az OLD-ok ciméhez (+9 jelenleg).
		xorwf	INDF0,f			; igy összehasonlitom, és az OLD-helyeket felülirom...
		movwi	0[INDF0]		; ...és azonnal újra felülirom az OLD-okat a jelenleg érkezett ÚJ parancsbájtokkal!! (akkor is, ha azonosak)
		btfss	ZERO		; ugrás ha AZONOSAK !
		bcf		equal_rx		; jelzés hogy legalább 1db NEM-AZONOS bájt van => ÚJFAJTA parancs érkezett !!
		addfsr	FSR0,d'64' - (addr_old - addr_rx) + 1	; vissza az ÚJ-ak cimére + a bájt-mutató lépik egyet(-8 jelenleg).
		decfsz	DCCbank_cntr,f	; van még az ÚJ-szerinti bájt-darabszámból?
		goto	more_compare			
;
		btfsc	equal_rx		; átugrás, ha a most vett ÚJ packet NEM-AZONOS a jelenlegi packettal.
		goto	same_packet_received	; de AZONOS, igy nincs átmásolás(mert minek is lenne)!
;-----------------------------------------------------------------------
packet_refill_toBANK_0;.............ideérkezéskor a "DCC_bank"-ban vagyunk!
		movlw	LOW(addr)	; #60: ide kell letölteni a vett új parancsot, további feldolgozás céljára!
		movwf	FSR0L
		clrf	FSR0H		; ezt ajánlatos nullázni!
		movfw	cmd_qty_rx
		movwf	DCCbank_cntr
		decf	DCCbank_cntr,f	; cim-LSB+command bájtokat kell csak letölteni, a csekk-bájtot nem kell! Még 2-bájtos cimzésnél sem!
		movf	addr_MSB_rx,f	; 2-bájtos a cimzés a most vett packetban? (ezt az IRQ-vétel már nullázta, ha 1-bájtos a cimzés!)		
		btfss	ZERO			; átugrás, ha csak 1-bájtos.
		decf	DCCbank_cntr,f	; mert 2-bájtos cimzés esetén a cim-MSB-t külön töltjük át!	
more_refill
		bsf		FSR0L,7		; $Ex-re mutat.($E0...$E4)
		movfw	INDF0		; felveszi a bájtot...
		bcf		FSR0L,7		; $6x-re mutat újra.($60...$64)
		movwf	INDF0		; ...és leteszi a bájtot.
		incf	FSR0L,f		
		decfsz	DCCbank_cntr,f	; van még átpakolandó?
		goto	more_refill
;
		movfw	cmd_qty_rx	; a packet-hosszat is...
		addlw	00fe		; ...2-vel csökkentés után(mert a CIM-et és a CHECK-et levonjuk)...
		movf	addr_MSB_rx,f	; 2-bájtos a cimzés a most vett packetban? (ezt az IRQ-vétel már nullázta, ha 1-bájtos a cimzés!)		
		btfss	ZERO		; átugrás, ha csak 1-bájtos.
		addlw	00ff		; 2-bájtos cimzés esetén még eggyel csökkentjük a darabszámot!	
	banksel INDF
		movwf	cmd_qty		; ...lerakjuk a további felhasználáshoz, mint a VALÓDI PARANCS-BÁJTOK darabszámát.
	banksel DCC_bank
		movfw	addr_MSB_rx	; és a 2-bájtos cimet is felvesszük,...(IRQ-vétel által:==00, ha 1-bájtos volt a cimzés!)
	banksel	INDF
		movwf	addr_MSB	; ...majd átrakjuk a 0.bankban lévõ helyére, és ezzel pl.nullázzuk is 1-bájtos cimzés esetén!
	banksel	DCC_bank
same_packet_received
		bcf		pkt_room_free	; most már felszabadithatjuk a helyet: jöhet új packet az azonosság/áttöltések után!
	banksel	INDF
		return		; innen kilépve: ha EQUAL_RX=1, akkor a jelenlegivel azonos parancs érkezett!!! És INDF-bankban vagyunk!!!

;ÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ
;__________________________________________________________________________________
;
;		
;===================================================================================================
;========= ------>> REGULARLY ACCELERATION/DECELERATION + SPEED/LOAD CONTROL <<------ ==============
;===================================================================================================
; FÕPROGRAMból rendszeresen meghivott rutin---> ha nem vesz új parancsot, akkor ide ~14,25usec-onként jut el.
; Idõtartama ~11usec + speed.load_control_byPDFF + [operation_on_effects] + (calculate_target_mV) + [adjust_direction]
;
accel.decel_speed.load_control		; ideérkezéskor az INDF-bankban vagyunk!!!!
;------------------------------------	
;
;::::::::::::::::::::::::::::::::::::
;::::::::::::::::::::::::::::::::::::
		btfss	enab.disab_SHUTTLE	; egyátalán: a CV49/5.bitjén engedélyezett az INGÁZÓ-ÜZEMMÓD? Átugrás, ha engedélyezett.
		goto	maybe_acc.dec_spd.load_ctrl_@Eng; ha nem engedélyezett a CV49/5.-en, akkor még esetleg lehet ENGINERING-MÓDban!!!!
;............................................
		btfss	SHUTTLE_on.off_byF6	; egyáltalán pedig: be van-e kapcsolva az INGÁZÓ-ÜZEMMÓD az [F6] által? Átugrás, ha bekapcsolva van.
		goto	maybe_acc.dec_spd.load_ctrl_@Eng; ha viszont az [F6]-tal nincs bekapcsolva, akkor még esetleg lehet ENGINERING-MÓDban!!!!
;............................................
		btfss	SHUTTLE_in_progres?	; vajjon most indul/folyamatban van a SHUTTLE-folyamat? Átugrás ha igen.
		goto	maybe_acc.dec_spd.load_ctrl_@Eng; ÁMDE: ha nincs folyamatban a SHUTTLE-mód, akkor még esetleg lehet ENGINERING-MÓDban!!!!
;::::::::::::::::::::::::::::::::::::::::::::::::
	pagesel	page_11			; az "acc.dec_spd.load_ctrl_@SHUTTLE"-rutin az 1. memória-lapon van!!
		call	acc.dec_spd.load_ctrl_@SHUTTLE
	pagesel	page_00			; visszatérés erre a 0. lapra.
	banksel	INDF
		return		;===> visszamegy a fõprogramba a "CALL	accel.decel_speed.load_control" meghivás alá !!!!!
;
;::::::::::::::::::::::::::::::::::::
;::::::::::::::::::::::::::::::::::::
;
;::::::::::::::::::::::::::::::::::::
;::::::::::::::::::::::::::::::::::::
maybe_acc.dec_spd.load_ctrl_@Eng
		btfss	enab.disab_ENGmode	; vajjon a CV49/7. bitjén egyáltalán engedélyezett a MOZDONYVEZETÕ-üzemmód ? Átugrás, ha engedélyezett.
		goto	continue_acc.dec_spd.dir_0	; ha nem engedélyezett a CV49/7.-en, akkor simán itt folytatjuk mint NORMÁL üzemelés!!!!
;............................................
		btfss	ENGmode_on.off_byF8			; és vajjon a MOZDONYVEZETÕ-üzemmód be van kapcsolva az [F8] által? Átugrás, ha BEkapcsolva van.
		goto	continue_acc.dec_spd.dir_0	; ha viszont az [F8]-cal nincs bekapcsolva, akkor simán itt folytatjuk mint NORMÁL üzemelés!!!!
;::::::::::::::::::::::::::::::::::::::::::::
	pagesel	page_11			; az "acc.dec_spd.load_ctrl_@EnginMode"-rutin is az 1. memória-lapon van!!
		call	acc.dec_spd.load_ctrl_@EnginMode
	pagesel	page_00			; visszatérés erre a 0. lapra.
	banksel	INDF
		return		;===> visszamegy a fõprogramba a "CALL	accel.decel_speed.load_control" meghivás alá !!!!!	
;::::::::::::::::::::::::::::::::::::::::
;::::::::::::::::::::::::::::::::::::::::
;
;______________________________________________________________________________________________________________________________________________
;---->>>>Az alábbiakban "normálisan==NEM SHUTTLE-üzemmódban" mûködik, tehát nem igényel speciális eljárást!!!!
;---->>>>Az alábbiakban "normálisan==NEM mozdonyvez-üzemben" mûködik, akár billentyûzetrõl akár forgatógombról érkezik parancs a vezérlõtõl!!!!
;----------------------------------------
continue_acc.dec_spd.dir_0;--------------
	banksel	INDF			
		movlw	main_cntr.4msec_limit	; számláló limitértéke ==dec91---> 91 * 44usec = 4,004 msec.
	banksel	DCC_bank
		subwf	main_cntr.4msec,w	; W= f-w= (main_cntr.4msec - dec91). VAGY: W= f-w= (main_cntr.4msec - ABC_STOP_current_limit)
	banksel	INDF
		btfss	CARY				; elérte a határt? Átugrás, ha elérte/átlépte.
		goto	just_spd.ld_control	; nem érte el: igy csak egy tényleges "speed.load_control"-t végzünk, változatlan "target_mV" értékkel!!
	banksel	DCC_bank 
		clrf	main_cntr.4msec		; lejárat után újra a kezdõértékre==nullára. Ide 3,99ms...4,06msec idõnként jut el!!
	banksel	INDF
;....................................
		call	operation_on_effects	; ====>> Ide 3,99ms...4,06msec idõnként jut el!!	
;....................................
		decfsz	SVCmode_timer,f		; SZERVIZ-mód idõzitése lejárt?
		goto	continue_acc.dec_spd.dir_1	; átugrás: még nem járt le.
		bcf		serviceMODE			; de lejárt: "SZERVIZ-módban vagyunk"-jelzõ törlése!
;....................................
continue_acc.dec_spd.dir_1
		decfsz	acce.dece_timer,f	; ez számol lefelé vagy a (CV#3 + CV#23), vagy a (CV#4 + CV#24) kezdõértékrõl! Átugrás, ha már nullára futott.
		goto	just_spd.ld_control	; még nem nulla: igy csak egy tényleges "speed.load_control"-t végzünk, változatlan "target_mV" értékkel!!
;.................................... 
		movfw	step_cntr.256		; ebben van a PILLANATNYI "speed/step.256" érték a lassitási/gyorsitási szakaszban.
		subwf	new_speed.256,w		; W= f-w= (new_speed.256) - (step_cntr.256)---> CÉL_speed.256 - PILLANATNYI_speed.256
		btfss	ZERO				; átugrás, ha már az elõzõ "accel.decel_speed.load_control" lefutásakor elérte a kivánt sebességet...
		goto	accel.decel_necessary	; továbbugrás: még nem érte el a kivánt sebességet.
;....................................
		incf	acce.dece_timer,f	; ...és ezesetben 1-et állitunk be a számlálóban, hogy a fenti "DECFSZ	acc.dec_timer,f" igy is jól mûködjön!	
		goto	new_speed.256_is_reached	; HURRÁ: elérte a kivánt sebességet---> csak IRÁNY-állitás(ha sebesség==0) + "speed_control" lesz!
accel.decel_necessary;...........
		btfss	CARY			; átugrás, ha a kivánt sebesség még mindig NAGYOBB, mint a jelenlegi--->tovább gyorsitani!
		goto	decel_necessary	; elugrás, mert a kivánt sebesség még mindig KISEBB, mint a jelenlegi--->tovább lassitani!
accel_necessary;.................
		incf	step_cntr.256,f	; eggyel növeljük a 256-ra normalizált sebesség-lépést!  Ide ~32,2msec-onként jut el, ha CV3==8.
		movfw	cv3.23_inRAM	; a gyorsitási-alapértéket újra betöltjük...
		movwf	acce.dece_timer	; ...az éppen most 0-ra futott gyorsitás/lassitási idõzitõ-számlálóba.
		goto	continue_acc.dec_spd.dir_2
decel_necessary;.................
		decf	step_cntr.256,f	; eggyel csökkentjük a 256-ra normalizált sebesség-lépést!  Ide ~24,1msec-onként jut el, ha CV4==6.
		movfw	cv4.24_inRAM	; a lassitási-alapértéket újra betöltjük...
		movwf	acce.dece_timer	; ...az éppen most 0-ra futott gyorsitás/lassitási idõzitõ-számlálóba.
;................................
continue_acc.dec_spd.dir_2	
		btfss	ZERO			; vajjon az összesitett gyorsitási(CV3+CV23)/lassitási(CV4+CV24) idõzités nulla? Átugrás, ha tényleg nulla.
		goto	cv3.23_cv4.24_notZERO
;................................
		movfw	new_speed.256	; ha nincs gyorsitás/lassitási idõzités beállitva(==0),...
		movwf	step_cntr.256	; ...akkor "step_cntr.256" azonnal felveszi a célértéket!!
		incf	acce.dece_timer,f; és ezesetben is 1-et állitunk be a számlálóban, hogy a fenti "DECFSZ	acc.dec_timer,f" 0 esetén is jól mûködjön!
;................................
cv3.23_cv4.24_notZERO 		
		call	calculate_target_mV	; mV-értékeket kalkulál a "step_cntr.256" transzformált lépésértékhez a "target_mV" regiszterbe.
;....................................
new_speed.256_is_reached
		movf	step_cntr.256,f
		btfss	ZERO			; vajjon nulla már a 256-ra normalizált sebesség-lépés(vagyis áll a LOCO)? Átugrás, ha már nulla.
					; ÁMDE ekkor még HARDVERESEN nem került nulla a CCPR1L-be--> ezért ezt majd az "adjust_direction" rutinban megvizsgáljuk!!
		goto	speed_notZERO_for_changingDIR	; ha még ez sem nulla, akkor végképpen nem lehet végrehajtani az irányváltást!
;................................
		btfsc	dir_changed		; van egyáltalán ÚJ igény az irányváltásra??/illetve már megtörtént az?? Átugrás ha nincs igény/megtörtént.		
		call	adjust_direction	; ===> csak ZÉRÓ-SEBESSÉGNÉL válthatunk irányt!!!! Bár a hardveres-állás-helyzetet ott még ellenõrzi!!
;------------------------------------
just_spd.ld_control
speed_notZERO_for_changingDIR
		call	speed.load_control_byPDFF	; a "target_mV" és az "xADRESH" -ból "result_PWM"-et kalkulál PDFF-szabályzás alapján!!
		return
;
;===================================================================================================
;============= ------>> accel/decel + speed/load control VÉGE <<------ =============================
;===================================================================================================
;
;
;===================================================================================================		
;==t_mV====t_mV====t_mV====t_mV====t_mV====t_mV====t_mV====t_mV====t_mV====t_mV====t_mV====t_mV=====
;===================================================================================================
calculate_target_mV	; ez a rutin mV-értékeket kalkulál a "step_cntr.256" transzformált lépésértékhez a "target_mV" regiszterbe.
					; Vagy a speed-tábla alapján(CV29:4==1), vagy másodfokú parabola[spline] alapján(CV29:4==0)
					; FUTÁSIDÕ by "mV.256_tabla": ~8/16/20/24usec ha pont rátalál, és 75usec ha közé esik !!	(Mérésekor IRQ letiltva volt!!)
					; FUTÁSIDÕ by_spline: ~520usec(kb mindig) @ 4MHz. 
;
		movf	step_cntr.256,f	; "step_cntr.256"= (0)1...255
		btfss	ZERO			; vajjon a 256-ra transzformált sebesség==nulla? Átugrás, ha igen.
		goto	speed.256_notZERO
;................................
		clrf	target_mV		; akkor ezt...
	banksel	DCC_bank
		clrf	target_mV.1		; ...és ezt is nullázni!
	banksel	INDF
		return		; sebesség==nulla---> KILÉPÜNK!!
;................................
speed.256_notZERO
		btfss	mV_from_spln.tabla	; átugrás, ha a CV29/4.bitje==1 !!
		goto	target_mV_by_spline	
;===========================================================================================
;===========================================================================================
target_mV_from_speed_tabla	; ez a rutin mV-értékeket kalkulál a "step_cntr.256" transzformált lépésérték alapján a speed-tábla felhasználásával!!
		movlw	HIGH(speed.256_tabla)	; keresés-mutató-MSB--> most: #0F
		movwf	FSR1H
		movlw	half_value_forSEARCHING	; a keresési segéd-kb-félértéket(==16dec)...
		movwf	akku1					; ...ide betöltjük,...
		addlw	LOW(speed.256_tabla)	; ...majd hozzáadva a tábla kezdõcimét(most: #D0),...
		movwf	FSR1L					; ...ide azonnal betöltjük, mint keresés-mutató-LSB-t.
;........................................>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>EZ ITT ALÁBB EGY ÜGYES, FELEZÉSES GYORS-KERESÉS MÓD!!!!!!!!
continue_seeking;................--> keressük a táblában, hogy az éppen aktuális "step_cntr.256" melyikek közé esik(vagy melyikkel egyenlõ)!!!!
		moviw	0[INDF1]				; W= a keresés során éppen ezt olvastuk be a táblából.
		subwf	step_cntr.256,w			; W=f-w= (step_cntr.256 - az éppen olvasott táblabeli érték)
		btfsc	ZERO					
		goto	found_equal.mV			; elugrás, mert pont rátalált az értékre(nem kettõ közé esik)!!
;::::::::::::::::::::::::::::::::::::::::
		btfsc	CARY					; átugrás, ha:	(step_cntr.256) < w, mivel az "=" már az elõbb kiszûrve!
		goto	cntr.256_bigger_thanW	; ÁMDE:	(step_cntr.256) > w, mivel az "=" már az elõbb kiszûrve!
cntr.256_smaller_thanW;..................
		bcf		last_bigger.smaller	; jelzés a végéhez: a felezõ(az akku.1-ben) nullára futásakor éppen még csökkenteni kéne az FSR1L-t!!
		lsrf	akku1,f				; tovább felezzük a mindenkori félértéket.
		btfsc	ZERO				; nullára csökkent már a felezés? Átugrás, ha még nem.
		goto	found_different.mV	; nulla lett: VÉGE a keresésnek!!
;....................................
		movfw	akku1
		subwf	FSR1L,f				; F= f-w= FSR1L_pillanatnyi - akku1_aktuális_felezett
		goto	continue_seeking	; tovább keresünk!
;....................................
cntr.256_bigger_thanW;...............
		bsf		last_bigger.smaller	; jelzés a végéhez: a felezõ(az akku.1-ben) nullára futásakor éppen még növelni kéne az FSR1L-t!!
		lsrf	akku1,f				; tovább felezzük a mindenkori félértéket.
		btfsc	ZERO				; nullára csökkent már a felezés? Átugrás, ha még nem.
		goto	found_different.mV	; nulla lett: VÉGE a keresésnek!!
;....................................
		movfw	akku1
		addwf	FSR1L,f				; F= f+w= FSR1L_pillanatnyi + akku1_aktuális_felezett
		goto	continue_seeking	; tovább keresünk!
;------------------------------------
found_different.mV;------------------
		btfsc	last_bigger.smaller	; átugrás, ha csökkentés-igénnyel jött ide--> ekkor már "step_cntr.256" értéke felettire mutat az FSR1L !!
		incf	FSR1L,f		; ha viszont növelés-igénnyel jött ide,akkor ez még kell, hogy...
		moviw	0[INDF1]	; ...mindenképpen a "step_cntr.256" értéke felettire mutasson az FSR1L !!	Felsõ-határt beolvassuk,...
;............................
		movwf	akku1		; ...és ide ideiglenesen lerakva a felsõ-határ.
		subwf	step_cntr.256,w	; W=f-w= (step_cntr.256 - felsõ_határ.256)
		movwf	multLSB		; ...és ez a különbség is ide ideiglenesen elrakva:	multLSB= (step_cntr.256 - felsõ_határ.256)
		moviw	--INDF1		; FSR1-et most az alsó-határra állitjuk, majd az beolvasva, és...
		subwf	akku1,w		; ...W=f-w= (felsõ_határ.256 - alsó_határ.256) == "D.256"-al jelöljük!...
		movwf	akku1		; ...majd az AKKU1-be elraktározzuk a "D.256" értékét, mert majd ez lesz az osztó!
		addwf	multLSB,f	; "multLSB"=(step_cntr.256-felsõ_határ.256) + (felsõ_határ.256-alsó_határ.256)=(step_cntr.256 - alsó_határ.256)==...
;...........................; ...=="d.256"-al jelöljük, mert ez lesz a szorzandó! Ekkorra az FSR1L már az alsó-határra mutat!
		movlw	HIGH(mV.256_tabla_inRAM)	; elõször is a RAM-beli tábla kezdõcimének MSB-jét beirjuk. CIM=$2050==$00A0 az 1.bankban!!!!
		movwf	FSR1H	
		movlw	LOW(speed.256_tabla)+1	; +1---> mivel az EEPROMban/RAMban a "mV.256_tabla"/"mV.256_tabla_inRAM" az 1.lépéstõl kezdõdik!
		subwf	FSR1L,w			; W=f-w= FSR1L - (táblakezdet+1)----> mutató a RAM-beli "mV.256_tabla_inRAM"-hoz.
		btfsc	CARY			; ha a SUB eredménye < 00(==FF), akkor átugrás, mivel ekkor "step_cntr.256"= 0...5 között van, és CARY==0 !!!!
		goto	over_0...5_@mV
between_0...5_@mV;...............
		clrf	target_mV		; RAM-beli-tábla-alsó-határnak az értéke nulla lesz most!
		movlw	LOW(mV.256_tabla_inRAM)	; ekkor a RAMban a "mV.256_tabla_inRAM" kezdõcimére állunk(ami most az 1.speed-hez tartozó mV-ra mutat).
		movwf	FSR1L
		moviw	0[INDF1]		; RAM-beli-tábla-felsõ-határ beolvasva a W-be...
		goto	continue_calculate	; ...és folytatás ott!
over_0...5_@mV;...................
		addlw	LOW(mV.256_tabla_inRAM)	; hozzáadva a RAMban a "mV.256_tabla_inRAM" kezdõcime.
		movwf	FSR1L
		moviw	0[INDF1]		; RAM-beli-tábla-alsó-határ beolvasva...
		movwf	target_mV		; ...és ide ideiglenesen lerakva.
		moviw	++INDF1			; RAM-beli-tábla-felsõ-határ is beolvasva a W-be.
continue_calculate;..............
		subwf	target_mV,w		; W=f-w= (RAM-tábla-alsó-határ-értéke - RAM-tábla-felsõ-határ-értéke beolvasva)
		sublw	00				; W=lit-w= (RAM-tabl-felsõ-hat-ért beolvasva - RAM-tabl-alsó-hat-ért) == "D.mV"-al jelöljük!---> a szorzó.
;................................
		call	multiply_8x8	; eredmény: [multMSB:multLSB] = (d.256) * (D.mV) ----> egyúttal ez lesz az osztandó is!
		movfw	akku1			; D.256----> az osztó.
		call	divide_16by8	; eredmény: W= [(d.256)*(D.mV)]/(D.256)---> az interpolációs-mV-érték ami a RAM-tábla két határa közé esik.
		addwf	target_mV,f		; "target_mV"= (RAM-tábla-alsó-határ-értéke + interpolációs-mV-érték)
;................................
		lslf	divendMSB,f		; a MARADÉK-ot 2-vel megszorzom...
		movfw	akku1			; ...elõveszem az OSZTÓ-t(==D.256)...
		subwf	divendMSB,w		; ...és kivonom:  W= f-w= (2*MARADÉK) - OSZTÓ ===> ha (2*MARADÉK) >= OSZTÓ ---> CARY==1--->kerekités!
		btfsc	CARY			; átugrás, ha NEM nagyobb: nincs kerekités.
		incf	target_mV,f 	; NAGYOBB/EGYENLÕ: felfelé kerekitem!
		movfw	target_mV
	banksel	DCC_bank
		movwf	target_mV.1		; ide is át kell tenni, mert a "DCC_bank"-ban futó IRQ is használja ezt!!
	banksel	INDF		
		return
;--------------------------------
found_equal.mV
		movlw	LOW(speed.256_tabla)+1	; +1--->mivel a RAMban a "mV.256_tabla_inRAM" az 1.lépéstõl kezdõdik!
		subwf	FSR1L,w			; W=f-w= FSR1L - (táblakezdet+1)----> mutató a RAM-beli "mV.256_tabla_inRAM"-hoz.
		addlw	LOW(mV.256_tabla_inRAM)	; hozzáadva a RAMban a "mV.256_tabla_inRAM" kezdõcime.
		movwf	FSR1L
		movlw	HIGH(mV.256_tabla_inRAM); itt ezt is kell.
		movwf	FSR1H
		moviw	0[INDF1]		; mV-érték beolvasva...	
		movwf	target_mV		; ...és ide lerakva.
	banksel	DCC_bank
		movwf	target_mV.1		; ide is át kell tenni, mert a "DCC_bank"-ban futó IRQ is használja ezt!!
	banksel	INDF
		return
;
;===========================================================================================
;$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$
target_mV_by_spline
		nop
;ez még várat magára!!!!!!!!!!!!!!!!!!!!!===>> ÁMDE: már megvan az 'ER-20'-ban, és néhány másban is!!!!!!!!!!!!!!!!!!!!!!
		return		
;$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$
;
;===================================================================================================
;==t_mV====t_mV====t_mV====t_mV====t_mV====t_mV====t_mV====t_mV====t_mV====t_mV====t_mV====t_mV=====
;===================================================================================================											
;
;
;===================================================================================================
;================= ------>> SPEED/LOAD CONTROL by PDFF-REGULATION <<------ =========================
;===================================================================================================
;
;	Nagyjából igy néz ki a PDFF-szabályozó elrendezése:
;	===================================================
;
;								  _______
;		  •-->----------R------->[ * Kpr ]----->-----Kpr*R----->--•
;		  |						  °°°°°°°					      V
;		  ^					  				        		      |(+)
;	 	  |      ___	  	      _______		   			     _V_
; --R---->¤---->|___|----error-->[ * Ki  ]--->---Ki*(R-FB)----->|___|--->-------PWM--->[ MOTOR ]--[ADC]
;			 (+)  ^				  °°°°°°°			   	    (+)	  ^ 								|		
;				  |(-)										      |(-)Kpf*FB						V
;				  |FB								           ___^___								|FB
;				  |	 									      [ * Kpf ]								|								
;				  ^									 	       °°°^°°°								|
;				  |											      |									V
;				  |											      ^									|
;				  •--<--------FB------<------------------<--------¤--<------FB------<------------<--•
;
;	Ennek alapján az átviteli függvénye:
;---------------------------------------
;
;	PWM = sum[Ki*(R-FB)] + Kpr*R - Kpf*FB		Bevezetve a Krf= Kpr/Kpf jelölést, adódik---> Kpr= Kpf * Krf. Igy az elõbbi egyenlet:
;
;	PWM = sum[Ki*(R-FB)] + Kpf*Krf*R - Kpf*FB	Kiemelve Kpf-et, adódik a programban használt alak:
;	
;	PWM = sum(i=1...n) {Ki*[R(i)-FB(i)]} + Kpf*[Krf*R(n) - FB(n)]	Aholis:
;	=============================================================
;	R: a Referencia-jel, alapjel, a cél amihez igazitani kell a kimenetet---> a programban "target_mV" a jele!
;	FB: Feed-Back, a visszacsatoló jel, amit a R-rel kéne azonosra hozni ---> a programban "xADRESH" a jele!
;	PWM: a szabályozó kimenõ/eredmény-jele, amivel a motort vezéreljük -----> a programben "result_PWM" a jele!
;	Ki: az integrált hiba-jel szorzója, jele a programban: KI (-->CV52 = dec130)==> 130/256~= 0,5
;	Kpf: a Proporcionális-Pseudo-Derivativ visszacsatoló szorzó, jele a programban: KP (-->CV51 = dec120)==> 120/256= 0,47
;	Kpr: a Proporcionális-Feed-Forward elõrecsatoló szorzó ==> KP*Kpdff/(256*256)= 120*180/(256*256)= 0,33
;	Krf: az elõbbi kettõbõl képezett Kpr/Kpf hányados, jele a programban: Kpdff (-->CV50 = dec180)==> 180/256= 0,70 [szokásosan 0...1]
;	Igy hát végül:
;	==========================================================================================================
;	"result_PWM"= sum(i=1...n){KI * [target_mV(i) - xADRESH(i)]}  +  KP * [Kpdff * target_mV(n) - xADRESH(n)]
;	==========================================================================================================
;	==========================================================================================================
;
;Tuning PDFF:
;------------
;The following three-step procedure shows how to tune PDFF velocity control:
;1. Tune Kpf. Kpf=0,707...1,5 good!
;Command a step velocity. Temporarily configure PDFF as a proportional-only controller by setting Kpr = 100% and Ki = 0. 
;	Raise Kpf as high as possible without causing overshoot or oscillation.
;2. Select Kpr for the application.
;• Set Kpr to 100% for applications which require the greatest response
;• Set Kpr to 65% for general applications
;• Set Kpr to 0% for applications which require the greatest low-frequency stiffness
;3. Raise Ki for 5% overshoot.

;Applications where a motor drives a worm gear often require maximum low-frequency stiffness. This is because
;worm gear mechanisms usually have a lot of friction. Without a high integral gain, worm gear systems pull in to
;position at the end of a move slowly. When people use PI controllers for worm-gear mechanisms, they sometimes
;are not pleased with the long settling times as sometimes result. PDFF control can help this problem because
;reducing Kpr=0 allows high integral gains, usually 8 - 10 times larger than the integral gain of a PI controller.
;	If Kpr=1, controller will become to a PI controller!
;	The higher the Kpr, the quicker the response. The lower the Kpr(with higher Ki), the higher the low-freq-stiffness. 
;--------------------------------------------------------------------------------------------------
;
;_______________________________________________________________________________________________________________________________________________
speed.load_control_byPDFF
	; ez a rutin számitja ki a "target_mV"(alapjel) és a "mV_measured==ADRESH"(visszacsatolt jel) alapján a jelenleg szükséges PWM-rátát,...
	; ...és teszi bele a "result_PWM" regiszterbe!! Az alkalmazott szabályozás: PDFF---> Pseudo-Derivative Control with FeedForward Gain!!
;	
		movfw	target_mV		; az elérni kivánt mV-érték!
		btfss	ZERO			; átugrás, ha STOP-hoz tartozó nulla-mV kéne...
		btfss	enabBEMFcontrol	; egyáltalán engedélyezett a CV49/0.bitjén a BEMF-szabályozás? Átugrás, ha igen. Ha disabled, akkor pedig...
		goto	LOCO_inSTOP_orBEMFdisab	; ...mert akkor rögtön nullát irunk a "result_PWM"-be! ...akkor pedig a "target_mV"-értékét irjuk bele!!
;................................
	banksel	DCC_bank
		subwf	target_mV_CUTOFF_limit,w	; W=f-w---> "target_mV_CUTOFF_limit" - "target_mV" ---> jelenleg 255 a határ. 
	banksel	INDF
		movfw	target_mV		; újra betöltjük az elérni kivánt mV-értéket!
		btfss	CARY			; átugrás, ha még alatta/egyenlõen vagyunk a sebesség/terhelés-szabályozási limitnek.
		goto	over_theCUTOFF_limit	; túlléptünk a limiten, nincs szabályozás: "target_mV"--->"result_PWM"
;................................
	banksel	DCC_bank
		btfss	ADC_started		; elinditottunk már egy újabb BEMF-mérést? Átugrás, ha igen.
		goto	new_BEMFmeas_not_started_yet; NEM: még nincs újabb mérés inditva, mert még mindig EBBEN a 15,1msec-os ciklusban vagyunk!
;................................
	ifdef	PROGRAMMER
		btfsc	ADC_conversion_ready; ADC-konverzió komplett? Átugrás, ha van kész méréseredmény.	
		goto	ADC_conversion_not_ready_yet
	endif			
;................................			
;------------------------------>>ide úgy érkezik, hogy a "DCC_bank"-ban van!! Amiben az "ADRESH" is található!! 
; calculate INTEGRAL control:
;IIIIIIIIIIIIIIIIIIIIIIIIIIII
;		
		movfw	ADRESH		; BEMF-mérés eredményét---> W-be.
	banksel	INDF
		bcf		pos.negFLAG	; alapból: hozzáadandó-jelzés---> "target_mV" >= ADRESH lesz.
		subwf	target_mV,w	; W= f-w= target_mV - ADRESH == (R[i] - FB[i])
		btfsc	CARY		; átugrás ha a "target_mV" < ADRESH ---> CSAK ekkor jelzek LEVONANDÓt(vagyis negativot).
		goto	cont_spd.ld_ctrl_1	; ha viszont: "target_mV" >= ADRESH ---> akkor marad a HOZZÁADANDÓ(vagyis pozitiv) jelzés!
		sublw	00			; W= 0-w= |target_mV - ADRESH| == |(R[i] - FB[i])|---> pozitivvá kell tenni az alábbi szorzáshoz!
		bsf		pos.negFLAG	; levonandó-jelzés---> "target_mV" < ADRESH.	
;............................
cont_spd.ld_ctrl_1		
		movwf	multLSB		; |(R[i] - FB[i])| van benne most---> szorzandó!		
		incf	multLSB,f	; úgy tûnik ez szükséges, de (még) nem értem hogy miért!!!!
		movfw	KI			; ---> szorzó
		call	multiply_8x8; [multMSB:multLSB]==> KI * (|target_mV - ADRESH|) == Ki*|(R[i] - FB[i])|
;
		movfw	target_mV
		subwf	INTx16_limit,w	; W= f-w= INTx16_limit(from CV116) - target_mV
		movfw	multMSB		; elõzetesen betöltöm a W-be az elõbbi szorzás eredményének MSB-jét: W= [KI * (|target_mV - ADRESH|)] /256...
		btfss	CARY		; átugrás, ha az elõbbi kivonás eredménye pozitiv vagy nulla--> az INTEG-LIMIT alatt vagyunk vagy épp a LIMITnél!
		goto	over_INTx16_limit	; elugrás---> a sebesség már az INTEG-LIMIT felett van, tehát nem lesz 16-tal szorzás!
;............................
;---->>>az alábbiakban -- kis sebességeknél -- 16-szorosára erõsitjük a KI hatását!!!!  W-ben itt a multMSB van!
		andlw	b'11110000'	; ...majd: ha "multMSB" felsõ-nibbléje nulla, akkor nem lesz túlcsordulás a (most következõ) 16-tal szorzáskor!!
		btfss	ZERO		; átugrás, ha nem keletkezik majd túlcsordulás, vagyis: "multMSB"= "0000 MSBnibLo" alakú.
		goto	would_overflow_@INTx16	; de sajnos túlcsordulna.
; 	MOST: multMSB=[0000+MSBnibLo] és multLSB=[LSBnibHi+LSBnibLo]. Majd szorzom 16-tal és osztom 256-tal! -->LESZ: W=[MSBnibLo+LSBnibHi] 
		movlw	00f0		
		andwf	multLSB,f	; MOST: multLSB=[LSBnibHi+0000)
		swapf	multLSB,f	; MOST: multLSB=[0000+LSBnibHi)
		swapf	multMSB,w	; MOST: W=[MSBnibLo+0000] ---> igy kerül a *16 MSB-je a W-be.
		iorwf	multLSB,w	; MOST VÉGÜL:---> W= [MSBnibLo+LSBnibHi] == {[KI * (|target_mV - ADRESH|)] /256} * 16 
		goto	cont_spd.ld_ctrl_2
;............................
would_overflow_@INTx16	
		movlw	00ff		; ha a 16-szoros szorzás túlcsordulást eredményezne, akkor ennyit érvényesitünk a 16-szoros hatásból.
;............................
over_INTx16_limit	; ideérkezve W-ben a "multMSB" értéke van, vagyis: W= [KI * (|target_mV - ADRESH|)] /256
cont_spd.ld_ctrl_2	; ideérkezve viszont: W= {[KI * (|target_mV - ADRESH|)] /256} * 16 	
		btfsc	pos.negFLAG		; átugrás, ha (még mindig): "target_mV" >= ADRESH ---> növelni kell!
		goto	need_reducing
;................................
		addwf	INTEGforPDFF,w	; W= f+w= INTEGforPDFF + w
		btfsc	CARY		; keletkezett túlcsordulás az összeadásnál? Átugrás, ha nem.
		movlw	00ff		; W== #FF, ha túlcsordulás keletkezett a összeadásnál.
		goto	finish_INTEG_filter
;................................
need_reducing
		subwf	INTEGforPDFF,w	; W= f-w= INTEGforPDFF - w
		btfss	CARY		; keletkezett alulcsordulás a kivonásnál? Átugrás, ha nem.
		clrw				; W==#00, ha alulcsordulás keletkezett a kivonásnál.
;................................
finish_INTEG_filter
		movwf	INTEGforPDFF	; ÚJ_INTEGforPDFF= elõzõ_INTEGforPDFF  +/- [KI * (|target_mV - ADRESH|)] /256 
;								; vagy: ÚJ_INTEGforPDFF= elõzõ_INTEGforPDFF  +/- {[KI * (|target_mV - ADRESH|)] /256} * 16
;.....................................................................................
;calculate PDFF-control:
;PPPPPPPPPPPPPPPPPPPPPPP
;
		bcf		pos.negFLAG	; alapból: hozzáadandó-jelzés---> "target_mV" >= ADRESH lesz.
		movfw	target_mV
		movwf	multLSB		; letéve a szorzáshoz: multLSB= target_mV---> szorzandó.
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;	subwf	Kpdff,w		; W= f-w= Kpdff - target_mV ----> ha "target_mV" > "Kpdff", akkor a "Kpdff"-szorzót a "target_mV"-tal helyettesitjük! 
;	btfss	CARY		; átugrás, ha: "target_mV" =< "Kpdff"
;	clrw			; W==0, ha: "target_mV" > "Kpdff" ------> ez az egész értelmetlen, ezért igy érvénytelenitem, és ekkor...
;	nop				; ...ezáltal MINDIG AZ EGÉSZ TARTOMÁNYBAN --NORMÁLISAN-- (Kpdff * target_mV) szorzódik össze!!!! 
;	addwf	multLSB,w	; ha:(target_mV=<Kpdff)->W=(Kpdff-target_mV)+target_mV==Kpdff. Ha:(target_mV>Kpdff)->W=0+target_mV==target_mV==>szorzó.
; itt volt a fenti kimeszelt(általam eddig nem kihasznált/semlegesitett) programrész, mely szerint:
; Ha:(target_mV=<Kpdff)---> W=(Kpdff-target_mV)+target_mV==Kpdff.	Ha viszont:(target_mV>Kpdff)---> W=0+target_mV==target_mV==> a szorzó.
; Igy tehát ha: (target_mV =< Kpdff)---> [multMSB:multLSB]= Kpdff * target_mV.
; Viszont ha:   (target_mV >  Kpdff)---> [multMSB:multLSB]= target_mV * target_mV 
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
		movfw	Kpdff		; ez a FENTIEK HELYETT került ide!!!!!! Igy most MINDIG ez érvényesül: [multMSB:multLSB]= (target_mV * Kpdff)!!!!!!
		call	multiply_8x8
;............................				
;...........................; "multMSB"-ben a (Kpdff*R[n])-szorzat MSB-je van, tehát az elõbbi szorzatot 256-tal osztottuk!
	banksel	DCC_bank		
		movfw	ADRESH		; BEMF-mérés eredményét---> W-be újra.
	banksel	INDF
		subwf	multMSB,w	; W= f-w= (Kpdff * target_mV) - ADRESH---> {Kpdff*R[n] - FB[n]}
		btfsc	CARY		; átugrás ha a (Kpdff * target_mV) < ADRESH ---> CSAK ekkor jelzek LEVONANDÓt(vagyis negativot).
		goto	cont_spd.ld_ctrl_3	; ha viszont: (Kpdff * target_mV) >= ADRESH ---> akkor marad a HOZZÁADANDÓ(vagyis pozitiv) jelzés!
		sublw	00			; W= 0-w= |(Kpdff * target_mV) - ADRESH| == |{(Kpdff*R[n]) - FB[n]}|---> pozitivvá kell tenni az alábbi szorzáshoz!
		bsf		pos.negFLAG	; levonandó-jelzés---> (Kpdff * target_mV) < ADRESH.
;............................
cont_spd.ld_ctrl_3	
		movwf	multLSB		; "multLSB"= |(Kpdff * target_mV) - ADRESH| ---> szorzandó.
		movfw	KP			; a szorzó.
		call	multiply_8x8; [multMSB:multLSB]= {|(Kpdff * target_mV) - ADRESH|} * KP ---> Kp * {(Kpdff*R[n]) - FB[n]}
;
		movfw	target_mV
		subwf	PROx16_limit,w	; W= f-w= PROx16_limit(from CV117) - target_mV
		movfw	multMSB	; elõzetesen betöltöm a W-be az elõbbi szorzás eredményének MSB-jét: [W= {|(Kpdff * target_mV) - ADRESH|} * KP /256]...
		btfss	CARY			; átugrás, ha az elõbbi kivonás eredménye pozitiv vagy nulla--> a PROPORC-LIMIT alatt vagyunk vagy épp a LIMITnél!
		goto	over_PROx16_limit	; elugrás---> a sebesség már a PROPORC-LIMIT felett van, tehát nem lesz 16-tal szorzás!
;............................
;---->>>az alábbiakban -- kis sebességeknél(jelenleg MINDIG!) -- 16-szorosára erõsitjük a KP hatását!!!! W-ben itt a multMSB van!
		andlw	b'11110000'	; ...majd: ha "multMSB" felsõ-nibbléje nulla, akkor nem lesz túlcsordulás a (most következõ) 16-tal szorzáskor!!
		btfss	ZERO		; átugrás, ha nem keletkezik majd túlcsordulás, vagyis: "multMSB"= "0000 MSBnibLo" alakú.
		goto	would_overflow_@PROx16	; de sajnos túlcsordulna.
; 	MOST: multMSB=[0000+MSBnibLo] és multLSB=[LSBnibHi+LSBnibLo]. Majd szorzom 16-tal és osztom 256-tal! -->LESZ: W=[MSBnibLo+LSBnibHi] 
		movlw	00f0		
		andwf	multLSB,f	; MOST: multLSB=[LSBnibHi+0000)
		swapf	multLSB,f	; MOST: multLSB=[0000+LSBnibHi)
		swapf	multMSB,w	; MOST: W=[MSBnibLo+0000] ---> igy kerül a *16 MSB-je a W-be.
		iorwf	multLSB,w	; MOST VÉGÜL:---> W= [MSBnibLo+LSBnibHi] == [{|(Kpdff * target_mV) - ADRESH|} * KP /256}] * 16 
		goto	cont_spd.ld_ctrl_4	
;............................	
would_overflow_@PROx16		
		movlw	00ff		; ha a 16-szoros szorzás túlcsordulást eredményezne, akkor ennyit érvényesitünk a 16-szoros hatásból.
;............................
over_PROx16_limit	; ideérkezve W-ben a "multMSB" értéke van, vagyis: W= [|(Kpdff * target_mV) - ADRESH|] * KP /256
cont_spd.ld_ctrl_4	; ideérkezve viszont: W= {[|(Kpdff * target_mV) - ADRESH|] * KP /256} * 16	
		btfsc	pos.negFLAG	; átugrás, ha (még mindig): (Kpdff*target_mV) >= ADRESH ---> növelni kell!
		goto	need_subtraction
;.....................................................................................
;signed-summa of INTctrl + PDFFctrl:
;
		addwf	INTEGforPDFF,w	; W= f+w= INTEGforPDFF+w == INTEGforPDFF + {[|(Kpdff * target_mV) - ADRESH|] * KP /256} * 16
		btfsc	CARY		; keletkezett túlcsordulás az összeadásnál? Átugrás, ha nem.
		movlw	overflow_value_forPWM	; W== #F0, ha túlcsordulás keletkezett a összeadásnál.
		goto	finish_PROPORC_filter
;................................
need_subtraction		
		subwf	INTEGforPDFF,w	; W= f-w == INTEGforPDFF - {[|(Kpdff * target_mV) - ADRESH|] * KP /256} * 16
		btfss	CARY		; keletkezett alulcsordulás a kivonásnál? Átugrás, ha nem.
		movlw	underflow_value_forPWM	; W==#00, ha alulcsordulás keletkezett a kivonásnál.
;----------------------------------------
finish_PROPORC_filter	; ****-> Mire ide végre úgy jut el, hogy NEM NULLA iródik a "result_PWM"-be(vagyis a "motorPWMduty"-ba):... 
 						; ...A teljes paket vételétõl számitva ~62msec telik el 10./24. elõre-sebesség esetén 0-ról indulva.
						; ...Ugyanakkor ~76msec telik el 10./24. hátra-sebesség esetén 0-ról indulva. És ezalatt 10...14 újabb paketot vesz!
LOCO_inSTOP_orBEMFdisab	; alább "00", vagy "target_mV" iródik a "result_PWM"-be!	
over_theCUTOFF_limit	; alább "target_mV" iródik a "result_PWM"-be!
;____________________________	
		movwf	result_PWM	; az ÚJ PDFF-es szabályozó érték a "motorPWMduty"-hoz---> beiródik az IRQ "BEMF_measure.set_motorPWM_inIRQ"-rutinjában!! 
	banksel	DCC_bank
		bcf		ADC_started	; egy újabb BEMF-mérés engedélyezése.
;............................
new_BEMFmeas_not_started_yet
ADC_conversion_not_ready_yet
	banksel	INDF
		return	
;
;===================================================================================================
;==================== ------>> speed/load control by-PDFF  VÉGE <<------ ===========================
;===================================================================================================
;
;
;
;
;EEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEE
;########################-- EFFECTs-handling --####################
;==================================================================
operation_on_effects
	banksel	INDF
		incf	effect_cntr,f	; ~4msec-onként léptetjük az effekt-számlálót, mely 0...255-->0...  között lépik!!
		btfsc	ZERO			; átugrás, ha még nem futott nullára.
		incf	pktTO_timer,f	; ha éppen nullára futott(4msec*256= ~1 másodpercenként), akkor ezt is léptetjük!
;ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
cont_effects;ßßßßßßßßßßßßßßßßßßßß
		movfw	effect_BITs
		andlw	b'11110000'
		btfsc	ZERO			; vajjon egyáltalán be van kapcsolva valamelyik FÕ-effekt(by F9...F12)?	Átugrás, ha igen.
		goto	maybe_autoDITCH	; ha a FÕ-effektek nincsenek bekapcsolva, akkor még esetleg engedélyezett és üzemelhet az AUTO-DITCH!!
;³³³³³³³³³³³³³³³³³³³³³³³³³³³³³³³³................................
anyEFFECT_isWORKING
		bcf		autoDITCH_isACTIVE	; jelzés: bármelyik BEkapcsolt EFFEKT esetén NEM MÛKÖDHETIK az AUTO-DITCH-LIGHT!
		btfsc	MAIN_ON.OFFbyDCC	; átugrás a FÕ-effektek végrehajtásához csak akkor, ha a FÕLÁMPÁK KIkapcsolva vannak a DCC-parancs által.
		goto	continue_effects_OTHERs	; ha viszont bekapva vannak a DCC által, akkor NINCS EFFEKT--> egybõl ott folytatjuk a FADE-IN/OUT-tal!!
		goto	continue_effects_GYRA	; nem ég a fõlámpa--> mehetnek a bekapcsolt NORMÁL EFFEKT-ek!!
;::::::::::::::::::::::::::::::::::::::::
maybe_autoDITCH;:::::::::::::::::::::::::
		btfss	ena.disa_autoDITCH	; vajjon egyáltalán engedélyezett az automatikus DITCH-LIGHT a CV49/3.bitjén? Átugrás, ha enabled. 
		goto	autoDITCH_NOTenabled
;....................................
		bsf		autoDITCH_isACTIVE	; jelzés: engedélyezett, vagyis mûködõ AUTO-DITCH-LIGHT esetén. Ez szükséges a DITCH-effekt RETURN-jéhez!
		movf	step_cntr.256,f		; no és vajjon mozgásban van-e a LOCO?
		btfsc	ZERO				; átugrás, ha mozog a LOCO--> mûködhet az automatikus DITCH-LIGHT!!
		goto	LOCO.speed_isZERO_@autoDITCH; ÁLL a LOCO--> AUTO-DITCH mûködését(a váltakozó villogást) leállítjuk!!
;.................................... 		
		call	DITCH_effect		; MOZOG a LOCO====>> végre meghívjuk a tényleges DITCH-LIGHT(a váltakozó villogás) rutinját!!!!!!!!
		bcf		SlowFade_set@autDIT	; MOZOG a LOCO--> töröljük a jelzõt, hogy a következõ leállásnál is indíthasson egy újabb FADE-IN-t!!
		return			; ==> mûködõ AUTO-DITCH-LIGHT esetében nincs értelme a FADE-IN/OUT meghívásának!!!!
;::::::::::::::::::::::::::::::::::::
LOCO.speed_isZERO_@autoDITCH;::::::::
		btfsc	MAIN_ON.OFFbyDCC	; átugrás akkor, ha a FÕLÁMPÁK KIkapcsolva vannak a DCC-parancs által.
		goto	MAIN_isON_byDCC_@autoDITCH	; ÁMDE: a lámpák bekapcsolva lennének a DCC-parancs által--> STOP-nál ezt érvényesítjük is!
;....................................
MAIN_isOFF_byDCC_@autoDITCH;.........
		btfsc	SlowFade_set@autDIT	; mûködõ AUTO-DITCH-LIGHT-nál megtörtént már STOP esetén az egyszeri SlowFade-OFF-indítása? Átugrás ha nem. 
		goto	continue_effects_OTHERs
;....................................
		bsf		SlowFade_set@autDIT	; ezzel jelezzük: STOP esetén az egyszeri SlowFade-OFF-indítása már megtörtént--> többször ne indítsuk!
		bcf		SlowFadeON_active	; biztonságból ezt töröljük.
		bsf		SlowFadeOFF_active	; igy jelezzük, hogy lágy-KIkapcsolási effektusra van szükség--> az EFFEKT-rutinban meg is fog történni!!
		clrf	SlowFade_cntr		; a számlálót pedig alapra állitjuk.
		goto	continue_effects_OTHERs	; és folytatjuk a FADE-IN/OUT-tal!!
;....................................
MAIN_isON_byDCC_@autoDITCH;..........
		btfsc	SlowFade_set@autDIT	; mûködõ AUTO-DITCH-LIGHT-nál megtörtént már STOP esetén az egyszeri SlowFade-ON-indítása? Átugrás ha nem.
		goto	continue_effects_OTHERs
;....................................
		bsf		SlowFade_set@autDIT	; ezzel jelezzük: STOP esetén az egyszeri SlowFade-ON-indítása már megtörtént--> többször ne indítsuk!
		bcf		SlowFadeOFF_active	; biztonságból ezt töröljük.
		bsf		SlowFadeON_active	; igy jelezzük, hogy lágy-BEkapcsolási effektusra van szükség--> az EFFEKT-rutinban meg is fog történni!!
		clrf	SlowFade_cntr		; a számlálót pedig alapra állitjuk.
		goto	continue_effects_OTHERs	; és folytatjuk a FADE-IN/OUT-tal!!
;------------------------------------
autoDITCH_NOTenabled
		bcf		autoDITCH_isACTIVE	; jelzés: mivel a CV49/3.bitjén nem engedélyezett, ezért NEM MÛKÖDHETIK az AUTO-DITCH-LIGHT!
		goto	continue_effects_OTHERs	; mivel idejutva a FÕ-effektek sincsenek bekapcsolva, ezért egybõl ott folytatjuk a FADE-IN/OUT-tal!!
;³³³³³³³³³³³³³³³³³³³³³³³³³³³³³³³³³³³³³³³³
;
;----------------------------------------
;GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGG
continue_effects_GYRA
		btfss	effect_BITs,7	; GYRA bekapcsolva? Átugrás, ha igen.
		goto	continue_effects_DITCH	; nincs bekapcsolva.
;=============================================================
GYRA_effect;----->kb. valódi GYRA, de vizszintesen!!!!===> az elsõ(vagy hátsó) FÕfényeket GYRA-hullámmal vezérli, ~1,5 másodperces periódussal!!!!
		movfw	effect_cntr
		andlw	b'00000011'		; csak minden negyedik 4msec-nál  lépteti a "GYRA_pointerRHT/LFT"-t, és ad új GYRA-LUMIN-értéket.
		btfss	ZERO
		goto	continue_effects_DITCH
;************************************			
		movlw	HIGH(GYRAduty_tabla)	; most: $0F40-tõl.
		movwf	FSR1H
;....................................
;....................................
for_RHT.LAMPs		
		btfsc	GYRA_pointer_dirRHT	; vajjon most éppen növekvõ-irányú(volt) a pointer léptetése? Átugrás, ha növekvõ.
		goto	GYRApointer_downwardRHT
GYRApointer_upwardRHT;..................
		incf	GYRA_pointerRHT,f
		movfw	GYRA_pointerRHT
		addlw	LOW(GYRAduty_tabla)	; ====>> A TÁBLA EGY LAPON(256 bájton) BELÜL LEGYEN !!!!!!!!
		movwf	FSR1L				; új pointer-értéket a tábla-mutatóba.
		movfw	GYRA_pointerRHT		; újra a mutatót, és....
		sublw	GYRAmain_period		; ...W= lit-w= 47 - GYRA_pointerRHT
		btfsc	CARY			; elérte a növekvõ RHT-pointer a (47+1)-et? Átugrás, ha elérte: innentõl csökkenteni kell a pointert!
		goto	GYRArefresh_endeRHT	; de még nem érte el: nyomás a befejezéshez!		
GYRApointer_downwardRHT;................
		bsf		GYRA_pointer_dirRHT	; ha egyszer idejutott(mert pl. elérte a 48-at) akkor csökkentésre kell állitani a flaget!
		decf	GYRA_pointerRHT,f	; itt áll vissza pl. 47-re!!		Igy a 47. PWM-width is érvényesül!!!!
		movfw	GYRA_pointerRHT
		addlw	LOW(GYRAduty_tabla)	; ====>> A TÁBLA EGY LAPON(256 bájton) BELÜL LEGYEN !!!!!!!!		
		movwf	FSR1L				; új pointer-értéket a tábla-mutatóba.
		movf	GYRA_pointerRHT,f		
		btfsc	ZERO			; már a nullán áll a pointer? Átugrás, ha még nem csökkent nullára---> simán nyomás a befejezéshez!
		bcf		GYRA_pointer_dirRHT	; ha nullán van, akkor növekvõ irányba kell állitani a flaget!		De a 0. PWM-width még érvényesül!!!!
GYRArefresh_endeRHT;....................
		moviw	0[INDF1]			; 4*4==16msec-onként egy új PWM-kitöltés értékét kiolvassuk a táblából,...
	banksel	DCC_bank
		movwf	RHTlumin_ACTUAL	; ...és beirjuk a JOBB-FÕLÁMPÁK SOFT-PWM-AKTUÁLIS-HATÁR regiszterébe!!	
	banksel	INDF		; 1db IRQ-softLUMIN-ciklus ideje=2,816msec(355Hz), igy a GYRA 16msec-os váltás-idejébe==> ~5,68 soft-periódus fér bele!!
;....................................
;....................................
for_LFT.LAMPs		
		btfsc	GYRA_pointer_dirLFT	; vajjon most éppen növekvõ-irányú(volt) a pointer léptetése? Átugrás, ha növekvõ.
		goto	GYRApointer_downwardLFT
GYRApointer_upwardLFT;..................
		incf	GYRA_pointerLFT,f
		movfw	GYRA_pointerLFT
		addlw	LOW(GYRAduty_tabla)	; ====>> A TÁBLA EGY LAPON(256 bájton) BELÜL LEGYEN !!!!!!!!
		movwf	FSR1L				; új pointer-értéket a tábla-mutatóba.
		movfw	GYRA_pointerLFT		; újra a mutatót, és...
		sublw	GYRAmain_period		; ...W= lit-w= 47 - GYRA_pointerLFT
		btfsc	CARY			; elérte a növekvõ LFT-pointer a (47+1)-et? Átugrás, ha elérte: innentõl csökkenteni kell a pointert!
		goto	GYRArefresh_endeLFT	; de még nem érte el: nyomás a befejezéshez!		
GYRApointer_downwardLFT;................
		bsf		GYRA_pointer_dirLFT	; ha egyszer idejutott(mert pl. elérte a 48-at) akkor csökkentésre kell állitani a flaget!
		decf	GYRA_pointerLFT,f	; itt áll vissza pl. 47-re!!		Igy a 47. PWM-width is érvényesül!!!!
		movfw	GYRA_pointerLFT
		addlw	LOW(GYRAduty_tabla)	; ====>> A TÁBLA EGY LAPON(256 bájton) BELÜL LEGYEN !!!!!!!!		
		movwf	FSR1L				; új pointer-értéket a tábla-mutatóba.
		movf	GYRA_pointerLFT,f
		btfsc	ZERO			; már a nullán áll a pointer? Átugrás, ha még nem csökkent nullára---> simán nyomás a befejezéshez!
		bcf		GYRA_pointer_dirLFT	; ha nullán van, akkor növekvõ irányba kell állitani a flaget!		De a 0. PWM-width még érvényesül!!!!
GYRArefresh_endeLFT;....................
		moviw	0[INDF1]			; 4*4==16msec-onként egy új PWM-kitöltés értékét kiolvassuk a táblából,...
	banksel	DCC_bank
		movwf	LFTlumin_ACTUAL	; ...és beirjuk a BAL-FÕLÁMPÁK SOFT-PWM-AKTUÁLIS-HATÁR regiszterébe!!
		clrf	lumin_cntr	
	banksel	INDF		; 1db IRQ-softLUMIN-ciklus ideje=2,816msec(355Hz), igy a GYRA 16msec-os váltás-idejébe==> ~5,68 soft-periódus fér bele!!
		goto	continue_effects_DITCH
;
;----------------------------------------
;DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDD
continue_effects_DITCH
		btfss	effect_BITs,6	; DITCH bekapcsolva? Átugrás, ha igen.
		goto	continue_effects_MARS	; ez nincs bekapcsolva.
;=============================================================
DITCH_effect;-----> valódi DITCH!!!!===> a két elsõ(vagy hátsó) FÕLÁMPÁT ellen-fázisban erõsiti-gyengiti, ~1 másodperces periódussal!!!!
		movfw	effect_cntr
		andlw	b'00000011'		; csak minden negyedik 4msec-nál ad új DITCH-LUMIN-értékeket.
		btfss	ZERO
		goto	NOTevery_fourth.4msec
;************************************			
		movlw	HIGH(DITCHduty_tabla)	; most: $0F70-tõl.
		movwf	FSR1H
;....................................
;....................................
		movfw	effect_cntr
		lsrf	WREG,w
		lsrf	WREG,w		; osztás 4-el--> igy ez lett a tényleges JOBB-DITCH-pointer.
		btfsc	WREG,5		; vajjon most éppen növekvõ-irányú JOBB-fény kell? Átugrás, ha növekvõ(effect_cntr=000...127-->W=00...31).
		sublw	003f  		; W=lit-w=63-w--> 128/4=32 esetén: W=31 lesz, 255/4=63 esetén: W=0 lesz(effect_cntr=128...255-->W=31...00).
		nop					; Igy ment át csökkenõbe!!
		addlw	LOW(DITCHduty_tabla)
		movwf	FSR1L		
		moviw	0[INDF1]	; az új JOBB-PWM-kitöltés értékét kiolvassuk a táblából,...
	banksel	DCC_bank
		movwf	RHTlumin_ACTUAL	; ...és beirjuk a JOBB-FÕLÁMPÁK SOFT-PWM-AKTUÁLIS-HATÁR regiszterébe!!
	banksel	INDF
;............................
		movfw	effect_cntr
		lsrf	WREG,w
		lsrf	WREG,w		; osztás 4-el--> igy ez lett a tényleges BAL-DITCH-pointer.
		btfsc	WREG,5		; vajjon most éppen növekvõ-irányú BAL-fény kell? Átugrás, ha növekvõ(effect_cntr=000...127-->W=00...31).
		sublw	003f  		; W= lit-w= 63-w--> 128/4=32 esetén: W=31 lesz, 255/4=63 esetén: W=0 lesz(effect_cntr=128...255-->W=31...00).
		nop					; Igy ment át csökkenõbe!!
		sublw	001f		; W= lit-w= 31-w ---> w=00 esetén W=31 lesz, és w=31 esetén: W=00 lesz. Igy ment át ellenfázisba!!
		addlw	LOW(DITCHduty_tabla)
		movwf	FSR1L
		moviw	0[INDF1]	; az új BAL-PWM-kitöltés értékét kiolvassuk a táblából,...
	banksel	DCC_bank
		movwf	LFTlumin_ACTUAL	; ...és beirjuk a BAL-FÕLÁMPÁK SOFT-PWM-AKTUÁLIS-HATÁR regiszterébe!!
		clrf	lumin_cntr	
	banksel	INDF		; 1db IRQ-softLUMIN-ciklus ideje=2,816msec(355Hz), igy a DITCH 16msec-os váltás-idejébe==> ~5,68 soft-periódus fér bele!!
;************************************
NOTevery_fourth.4msec
		btfsc	autoDITCH_isACTIVE	; átugrás a következõ effektekhez(MARS és a továbbiak), ha az "AUTO-DITCH-LIGHT" nincs aktívan üzemben!	
									; vagy: átugrás "nem minden negyedik" esetén, ha az "AUTO-DITCH-LIGHT" nincs aktívan üzemben!
		return		; ==> aktívan mûködõ AUTO-DITCH-LIGHT esetében persze semmiképp sincs értelme a MARS-EFFEKT(és a továbbiak) meghívásának!!!!
;------------------------------------
		goto	continue_effects_MARS	; normál-DITCH esetén viszont a következõvel(MARS) folytatjuk!!		
;
;----------------------------------------
;MMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMM		
continue_effects_MARS
		btfss	effect_BITs,5	; MARS bekapcsolva? Átugrás, ha igen.
		goto	continue_effects_PULSE	; ez nincs bekapcsolva.
;=============================================================
MARS_effect;----->kb. valódi MARS!!!!===> a két elsõ(vagy hátsó) FÕLÁMPÁT MARS-hullámmal egyszerre erõsiti-gyengiti, ~1 másodperces periódussal!!!!
		movfw	effect_cntr
		andlw	b'00000011'		; csak minden negyedik 4msec-nál ad új MARS-LUMIN-értéket.
		btfss	ZERO
		goto	continue_effects_PULSE
;************************************
		movlw	HIGH(MARS_pwm_tabla); most: $0F90-tõl.
		movwf	FSR1H
;....................................
;....................................		
		movfw	effect_cntr
		lsrf	WREG,w
		lsrf	WREG,w			; osztás 4-el--> igy ez lett a tényleges MARS-pointer.
		btfsc	WREG,5			; vajjon most éppen növekvõ-irányú fény kell? Átugrás, ha növekvõ(effect_cntr=000...127-->W=00...31).
		sublw	003f  			; W= lit-w= 63-w--> 128/4=32 esetén: W=31 lesz, 255/4=63 esetén: W=0 lesz(effect_cntr=128...255-->W=31...00).
		nop						; Igy ment át csökkenõbe!!
		addlw	LOW(MARS_pwm_tabla)
		movwf	FSR1L		
		moviw	0[INDF1]		; 4*4==16msec-onként egy újabb PWM-kitöltés értékét olvassuk ki a táblából,...
	banksel	DCC_bank
		movwf	RHTlumin_ACTUAL	; ...és beirjuk a JOBB-FÕLÁMPÁK SOFT-PWM-AKTUÁLIS-HATÁR regiszterébe,...
		movwf	LFTlumin_ACTUAL	; ...valamint a BAL-FÕLÁMPÁK SOFT-PWM-AKTUÁLIS-HATÁR regiszterébe is!!
		clrf	lumin_cntr
	banksel	INDF		; 1db IRQ-softLUMIN-ciklus ideje=2,816msec(355Hz), igy a MARS 16msec-os váltás-idejébe==> ~5,68 soft-periódus fér bele!!
		goto	continue_effects_PULSE
;	
;PPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPP
continue_effects_PULSE
		btfss	effect_BITs,4	; SPEED-DEPENDENT bekapcsolva? Átugrás, ha igen.
		return				; RETURN, mert bármely EFFEKT esetén a FÕlámpák kikapcsolva kell legyenek DCC-parancs által, igy nem kell SLOW-FADE!
;=============================================================
SPEED_DEPENDENT_effect;-----> sebesség-függõ sûrûséggel villogtatja(16msec) a felsõ keresõfényt: 16 lépésben, 125msec...2,0 sec periódussal!!!!
		movfw	effect_cntr
		andlw	b'00000001'		
		btfss	ZERO				; ha "0" volt a legalsó bit, akkor átugrás, igy ezáltal...
		return				; RETURN, mert EFFEKTEK esetén a FÕlámpák kikapcsolva kell legyenek DCC-parancs által, igy nem kell SLOW-FADE!
;************************************
		incf	speed_dep_cntr,f	; ...ez a számláló csak minden második 4msec-ban lépik==8 msec-onként! És ekkor értéke szerint bekap/vagy nem.
		movlw	HIGH(SPEED.dep_tabla)	; most: $0FF0-tól.
		movwf	FSR1H
		movfw	step_cntr.256
		swapf	WREG,w				; osztás 16-tal, ezáltal a "step_cntr.256"=0...255 tartományból W=0...15 lesz!!
		andlw	0f
		addlw	LOW(SPEED.dep_tabla)
		movwf	FSR1L
		moviw	0[INDF1]			; az aktuális sebességhez tartozó villogás-periódus-idõ kiolvasva a táblából.
		subwf	speed_dep_cntr,w	; W= f-w= speed_dep_cntr - tábla-érték---> ha azonos/túllépte, akkor: CARY==1 !!
		btfss	CARY				; átugrás, ha éppen most érte el/lépte át a számláló az aktuális táblabeli értéket!
		goto 	OFF_speed.dep		; még nem érte el!
;------------------------------------
ON_speed.dep;------------------------
		clrf	speed_dep_cntr		; elõször is ezt nullázzuk a következõ villantás eléréséhez.
		movlw	3f					; majd ezzel a maximális-fényerõt-reprezentáló értékkel...
	banksel	DCC_bank	
		movwf	RHTlumin_ACTUAL		; ...feltöltjük a JOBB-FÕLÁMPÁK SOFT-PWM-AKTUÁLIS-HATÁR regiszterét,...
		movwf	LFTlumin_ACTUAL		; ...valamint a BAL-FÕLÁMPÁK SOFT-PWM-AKTUÁLIS-HATÁR regiszterét is!! 
		clrf	lumin_cntr
	banksel	INDF
		return				; RETURN, mert EFFEKTEK esetén a FÕlámpák kikapcsolva kell legyenek DCC-parancs által, igy nem kell SLOW-FADE!
;------------------------------------
OFF_speed.dep;-----------------------
		decfsz	speed_dep_cntr,w	; átugrás, ha a "speed_dep_cntr" értéke éppen még csak ==1, mert ekkor még nem kapcsoljuk ki--> 2*8=16msec!!
		goto 	$+2
		return				; RETURN, mert EFFEKTEK esetén a FÕlámpák kikapcsolva kell legyenek DCC-parancs által, igy nem kell SLOW-FADE!
;------------------------------------
	banksel	DCC_bank	
		clrf	RHTlumin_ACTUAL		; 16msec elteltével--> JOBB+BAL-lámpákat kikap!! Persze ideérkezve a legtöbbször úgyis kikapva voltak!
		clrf	LFTlumin_ACTUAL
		clrf	lumin_cntr
	banksel	INDF					; Ilymódon egy impulzus hossza= 16msec lesz!!
		return				; RETURN, mert EFFEKTEK esetén a FÕlámpák kikapcsolva kell legyenek DCC-parancs által, igy nem kell SLOW-FADE!
;
;___________________________________________
;OOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOO
;TTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTT
;HHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHH
;EEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEE
;RRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRR
;sssssssssssssssssssssssssssssssss
continue_effects_OTHERs;----> SLOW-FADE-IN-OUT
;::::::::::::::::::::::::::::::::::::::::::::
;::::::::::::::::::::::::::::::::::::::::::::
cont_effects_OTHERs.SlowFade;;;;;;;;;
SlowFadeON.OFF_fromDirChg;;;;;;;;;;;;
		btfsc	SlowFadeON_active	; vajjon tart még a lágy-BEkapcsolási folyamat? Átugrás, ha nem tart vagy nem is lett indítva.
		goto	cont_SlowFadeON.OFF	; ÁMDE: BEkap tart/indított.
;....................................
		btfss	SlowFadeOFF_active	; de vajjon tart-e még a lágy-KIkapcsolási folyamat? Átugrás, ha még tart vagy éppen indítva lett.
		goto	cont_effects_OTHERs.xxxxxxxx	; ===> sem a lágy-BEkapcsolás sem a lágy-KIkapcsolás nincs folyamatban!
;************************************
cont_SlowFadeON.OFF;.................
		movfw	effect_cntr
		andlw	b'00000011'		; csak minden 4.-nél lépteti a "SlowFade_cntr" számlálót és ad új FADE-LUMIN-értéket.
		btfss	ZERO
		goto	cont_effects_OTHERs.xxxxxxxx
;....................................
		movfw	SlowFade_cntr	
		sublw	.63				; W= lit-w= dec63 - SlowFade_cntr
		btfss	CARY			; átugrás, ha még tart a folyamat.
		goto	fadeON.OFF_end	; de már elõzõ INCF-nél túllépte a dec63-at---> végetért a lágy-BEkap/KIkap folyamat! 
;................................
SlowFade_still_active;...........
		movlw	HIGH(FADEi.o_pwm_tabla_inRAM)	; a már átkalkulált tábla kezdõ-cime ez a RAM-ban.
		movwf	FSR1H
		movlw	LOW(FADEi.o_pwm_tabla_inRAM)
		movwf	FSR1L
		movfw	SlowFade_cntr
		btfss	SlowFadeON_active	; átugrás, ha a "SlowFadeON" az aktív (de ekkor persze a "SlowFadeOFF" inaktív)!	
		sublw	.63					; W= lit - w= dec63 - cntr---> cntr=0 esetén: W=dec63;		cntr=dec63 esetén: W=00 lesz.
									; vagyis: ON-aktív esetén növekvõ értékeket olvas ki a táblából, OFF-aktív esetén pedig csökkenõket!!
		addwf	FSR1L,f				; FSR1H/L most az éppen aktuális PWM-értékre mutat a táblában-->elsõként a 0. vagy a 63. elemre.
		btfsc	CARY
		incf	FSR1H,f
;....................................
		incf	SlowFade_cntr,f		; 16msec-onként lépik egyet, igy a teljes fényerõ elérése: 16msec * 64lépés = ~1 másodpercig tart!!
		moviw	0[INDF1]			; táblabeli --"lamps_dimmer"-hez már igazított-- érték behozva,...
	banksel	DCC_bank
		movwf	RHTlumin_ACTUAL		; ...és beirjuk a JOBB-FÕLÁMPA SOFT-PWM-AKTUÁLIS-HATÁR regiszterébe!!
		movwf	LFTlumin_ACTUAL		; ...és beirjuk a BAL-FÕLÁMPA SOFT-PWM-AKTUÁLIS-HATÁR regiszterébe!!
		clrf	lumin_cntr			; szükségtelen!!!!!!
	banksel	INDF
		nop				; 1db IRQ-softLUMIN-ciklus ideje=2,816msec(355Hz), igy a FADE 16msec-os váltás-idejébe==> ~5,68 soft-periódus fér bele!!
		goto	cont_effects_OTHERs.xxxxxxxx
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
fadeON.OFF_end;;;;;;;;;;;;;;;;;;;;;;;
		bcf		SlowFadeON_active	; igy jelezzük, hogy már lejátszódott egy lágy-BEkapcsolási effektus!
		bcf		SlowFadeOFF_active	; igy jelezzük, hogy már lejátszódott egy lágy-KIkapcsolási effektus!
		clrf	SlowFade_cntr		; ezt pedig --elõkészitésként-- nullázzuk a majdan következõ újra-lágy-be/ki-kapcsolás számára!
		clrf	effect_cntr			; nem árt nullázni.
		goto	cont_effects_OTHERs.xxxxxxxx
;	
;::::::::::::::::::::::::::::::::::::::::::::
;::::::::::::::::::::::::::::::::::::::::::::
cont_effects_OTHERs.xxxxxxxx;;;;;;;;;;;;;;;;;
		nop		; ====>> FIGYELEM: innen tér vissza a "CALL operation_on_effects" hívása alá is, de innen tér vissza ...
		return	; ...a DIR-CHANGE-rutinból történt meghívásához is!! Ha az OTHERs elé még más kerül, akkor így kell: lásd az "Sr-2"-ben!!!!!!!!
;
;ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
;
;eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee
;&&&&&&&&&&&&&&&&&&&&&&&&&-- effects vége --&&&&&&&&&&&&&&&&&&&&&&&
;==================================================================
;
;ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
;>>>>>>>>>>>>>>>>>>>>>>fõprogram szubrutinjainak VÉGE <<<<<<<<<<<<<<<<<<<<<<<<<<<<<
;ssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssss
;
;
;
;=========================================================================================
;CMD-GENERÁL CMD-GENERÁL CMD-GENERÁL CMD-GENERÁL CMD-GENERÁL CMD-GENERÁL CMD-GENERÁL     | 
;CMD-GENERÁL ----- a beérkezett PARANCS(ok) végrehajtása: RUTIN -----CMD-GENERÁL         |
;________________________________________________________________________________________| 
packet_execution;....... figyelem: CALL-al van meghivva !!!!!!!!!!
	banksel	INDF
		clrf	pktTO_timer		; újra törlöm a paket-timeout-számlálót, mivel ÉRVÉNYES paketot vettem!!
;*******************************;
;*******************************;
		btfss	enabBASIC_ack	; átugrás, ha ez engedélyezve van a CV49-en: akkor az IDLE-ket ne tárolja le az "_OLD"-okra,...
		goto	check_identity	; DE: nincs engedélyezve!====> ekkor folyamatosan ismétlõdõ azonos/nem-azonos villantások vannak "CV-verify"-nál!!
;--------------------------------
	banksel	DCC_bank			; ...ezáltal elkerülve az állandóan beérkezõ(nem-azonosnak talált) CV-paketok által okozott rángatódzást!!
		movf	addr_MSB_rx,f	; ...valamint a "CV-verify"-nál folyamatosan ismétlõdõ azonos/nem-azonos villantásokat!! 
		btfss	ZERO			
		goto	check_identity	; folytatás, mert IDLE esetén a cim-MSB==00 kell legyen!
		comf	addr_rx,w
		btfss	ZERO			; átugrás, ha cim=#FF volt: talán IDLE !
		goto	check_identity	; folytatás, mert hát nem IDLE!
		movf	cmd1_rx,f		; #FF cim után: vajjon 00-ás a parancsbájt?...
		btfss	ZERO			; ...igen, tehát: IDLE 
		goto	check_identity	; itt folytatjuk ugyan, bár HIBA: #FF ugyan a CIM, de a 2. bájt nem #00 !
		bcf		packet_ready	; mivelhogy végülis egy teljes paket érkezett, tehát lehessen újabbat fogadni!!	
		goto	broadcast_IDLE_command	; IDLE-jött (3db bájttal), ahol a 2. bájt=#00.===> EKKOR KIHAGYJUK AZ IDENTITYT ÉS FÕLEG AZ ÁTTÖLTÉST!!!!
;*******************************;
;*******************************;
check_identity ;.................
	banksel	INDF
		bcf		fails			; elõbeállitás: nincs hiba.
		call	identity_check_and_refill	; visszatérve a "BCF packet_room_free" is megtörtént!! És az INDF-bankban vagyunk!!
	banksel	DCC_bank
		btfss	equal_rx		; átugrás, ha a most vett ÚJ packet AZONOS a jelenlegi packettal.
		goto	new_packet_received	; továbbugrás végrehajtásra, ha NEM-AZONOS!!====> VIGYÁZZ: a "DCC_bank"-ban vagyunk!!!!!!!!
	banksel	INDF				
		return		; AZONOS esetén!
;------------------------------------
;====================================	
new_packet_received	;----------------
	banksel	INDF
		bcf		cmd_forConsist_addr	; alapból: nem a Consist-cimre érkezett a parancs!
;...........broadcast?...............
		movfw	addr
		iorwf	addr_MSB,w
		btfsc	ZERO			; átugrás, ha valamelyik/mindkettõ nem nulla.
		goto	BROADCAST_commands	; mindkét CIM-bájt ==00, tehát valamilyen FOR-ALL-DEKÓDER parancs lesz !!
;...........idle?....................
		movf	addr_MSB,f
		btfss	ZERO
		goto	continue_distribution	; folytatás, mert IDLE esetén a cim-MSB==00 kell legyen! 
		comf	addr,w
		btfss	ZERO				; átugrás, ha cim=#FF volt: talán IDLE !
		goto	continue_distribution	; folytatás, mert hát nem IDLE!
		movf	cmd1,f				; #FF cim után: vajjon 00-ás a parancsbájt?...
		btfss	ZERO					; ...igen, tehát: IDLE 
		goto	unidentified	; HIBA: #FF ugyan a CIM, de a 2. bájt nem #00 !	
		goto	broadcast_IDLE_command	; IDLE-jött (3db bájttal), ahol a 2. bájt=#00.
;...........saját cimre?.................
continue_distribution
		movfw	addr
		xorwf	Operative_adrLO,w
		btfss	ZERO				; átugrás, ha a cim-LSB AZONOS az éppen érvényben lévõ decoder/consist-cimmel!
		goto	maybe_3MOREcmd_forDecoder_addr	; már a cim-LSB sem azonos--> lehet még: 3 fajta parancs a dekóder cimére, vagy SERVICE-mód.
		movfw	addr_MSB
		xorwf	Operative_adrHI,w
		btfsc	ZERO				; átugrás, ha viszont a cim-MSB nem azonos--> lehet még: funkció-parancs a dekóder cimére, vagy SERVICE-mód.
		goto	cmd_distrib_if_Operative_addresd; a cim-MSB is AZONOS az éppen érvényben lévõ Decoder/Consist-cimmel, tehát EZ a LOCO a cimzett!!
;									==>> cim-LSB és cim-MSB is azonosak: lehet 1-bájtos cimzés(ekkor cim-MSB==00) vagy lehet 2-bátos a cimzés!!
;...........3 parancs CV1 cimre?......
maybe_3MOREcmd_forDecoder_addr
		movfw	addr
		xorwf	Decoder_adrLO,w
		btfss	ZERO			; átugrás: cim-LSB már azonos a tényleges Decoder-cimmel
		goto	maybe_service_mode
		movfw	addr_MSB
		xorwf	Decoder_adrHI,w
		btfss	ZERO			; átugrás: cim-MSB is azonos a tényleges Decoder-cimmel(mégha a cim-MSB==00 is!)
		goto	maybe_service_mode
;
		movfw	cmd1
		andlw	b'11100000'		; maszkoljuk a 3-bites Instruction-Type mezõt(CCCx xxxx)
		btfsc	ZERO		; átugrás, ha NEM NULLA (==000) a mezõ.
		goto	cmd_distrib_@DECONSISonDecod_adr; CCC a parancsban== "000", tehát ez egy DECODER/CONSIST_CONTROL parancs a DEKÓDER cimére!!
		xorlw	b'11100000'
		btfsc	ZERO		; átugrás, ha NEM HETES (==111) a mezõ.
		goto	cmd_distrib_@CVcmd_onDecoder_adr; CCC a parancsban== "111", tehát ez egy CONFIG_VARYABLE_ACCESS parancs a DEKÓDER cimére!!
		btfss	cmd1,7				; 7.bit==1 ?
		goto	maybe_service_mode
		btfsc	cmd1,6				; 6.bit==0 ?
		goto	maybe_service_mode
		goto	cmd_distrib_@FUNC_onDecoder_addr; bit 7:6 a parancsban== "10", tehát ez egy FUNCTION_ONE/FUNCTION_TWO parancs a DEKÓDER cimére!!
;...........service cimre?...........
maybe_service_mode
		movf	addr_MSB,f
		btfss	ZERO
		goto	not_for_this_LOCO	; HIBA: szerviz-módnál cim-MSB==00 kell legyen!
		movfw	addr
		andlw	00f0		; alsó nibble nullázása
		xorlw	70
		btfss	ZERO		; cim felsõ nibble ==#70-nel? Átugrás, ha igen.
		goto	not_for_this_LOCO	; szerviz-mód cimének #70...#7F (112...127) közé kell esnie!
		goto	SERVICE_MODE;---------------> akkor TÉNYLEG -- talán -- mégiscsak szerviz-mód lesz!!!!!
;.......................................................
;-------------------------------------------------------	
BROADCAST_commands;..............	
		decf   	cmd_qty,w		; ha 3db-os a paket, akkor itt most 0-érték lesz!
		btfss  	ZERO
		goto   	broadcast_command_extended	;több mint 3 db-os paket esetén !!
		movfw	cmd1	
		btfsc  	ZERO			; az elsõ command-bájt is ==#00 ?  Átugrás, ha az elsõ command-bájt nem=#00 !!
		goto   	broadcast_soft_RESET_command; de nulla, tehát szoftver-reset kell !!				
;................................				
broadcast_STOP_command	
		andlw 	b'11000000'
		xorlw 	b'01000000'
		btfss 	ZERO			; átugrik, ha a felsõ két bit=01, akkor tényleg valamilyen broadcast-stop parancs jött!!
		goto   	unidentified	; hát nem 01 volt, tehát HIBA.
		btfss  	cmd1,0			; átugrás, ha a 0.bit==1, mert ekkor tényleg EMERGENCY-STOP szükséges!							 
		goto	normal_stop		; 0.bit==0-->NORMÁL-STOP esetén: spd.dir_cmd=xxx0-0000, new_speed=00, new_pwm=00, CCPR1L=00, +RETURN ottan!!
		goto   	broadcast_em_STOP; mivel a 0.bit==1, AZONNALI EMERGENCY-STOP KELL !!! (RETURN majd onnan lesz)
; Az ÉN vezérlõm természetesen ezt az "EMERGENCY-STOP" parancsot adja ki(KÜLÖN PIROS GOMB!), azért hogy arra MINDEN LOCO reagáljon!!!!!!!!!!!!!!!
;................................
;................................
thisLOCO_soft_RESET_command	;---- erre a LOCOra jött "decoder_control" parancs miatt!
broadcast_soft_RESET_command;---- az elsõ command-bájt=#00 volt, SZOFTVER-RESETet kell végrehajtani !!
		nop
		call   broadcast_em_STOP; elõször is AZONNAL leállitjuk a LOCOt !!
		movlw	06
		movwf	SVCmode_timer
		bsf		serviceMODE		; van ennek értelme???? TOTÁL NINCSEN, ===>>lásd alább a SERVICE-MODE 4.sorában!!!!
;
	banksel	STKPTR				; Eggyel csökkentjük a stack-mutatót, mivel a "packet_execution" CALL-lal lett meghívva...
		decf	STKPTR,f		; ...és az itt következõ GOTO-val 1db RETURN-cim benneragadt volna a STACKben !!!!!!
	banksel	INDF
		goto	main_inic_@softRESET	; elmegyünk a MAJDNEM-legelejére, mintha MAJDNEM-most tennénk a sinre!! 
;										; De a bejelentkezõ villogások és késleltetések elmaradnak!!!!
;----------------------------------------
broadcast_IDLE_command;..................
	banksel	BAUDCON
		btfsc	SPBRG,7			; vajjon POWER-ON-RESET utáni elsõ IDLE megérkezésekor jöttünk ide? Átugrás, ha igen,...
		goto	not_the_first_IDLE	; ámde ez már a második/sokadik IDLE-parancs---> ekkor a várakozás és villogások kimaradnak!!!!
;................................
		bsf		SPBRG,7			; ...és rögtön 1-essel jelezzük is, hogy MEGTÖRTÉNT az elsõ IDLE-parancs fogadása, továbbá ezzel...
;								; ...azt is jelezzük, hogy egy esetleges SOFT-RESET parancs esetén is ki kell hagyni a kivárásokat!!!!
	banksel	INDF
	pagesel	page_11		; az alábbiak az 1. program-memória lapon vannak($0800...).
		call	msec_600_11	; csak kivárások.
		call	msec_600_11
		call	cv_same_11	; sinre-helyezési illetve buster-bekapcsolási 3-3 hosszabb villantás elöl+hátul.
	pagesel	page_00		; visszatérünk erre az induló-lapra.
;
not_the_first_IDLE;..............
	banksel	INDF
		return		; az elsõ IDLE vételekor ~4,8 másodperc alatt jut el ide!!!!
;
;÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷
;CMD-GENERÁL --- a beérkezett parancs(ok) végrehajtásának a vége  ---CMD-GENERÁL 
;÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷
;
;
;SSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSS
SERVICE_MODE
	banksel	INDF
		movlw	06
		movwf	SVCmode_timer		; feltöltjük a számlálót---> 6 * 4msec = 24msec
		bsf		serviceMODE	; ===>>Azért kellett ez ide, mert az alábbi feltétel-vizsgálat totál nem alkalmazható,...
							; ...mivel a LOKMAUS-2 nemigen küld KÖZVETLEN elõtte RESET-et!!	
		btfss	serviceMODE			; vajjon be van kapcsolva a SZERVIZ-MÓD? Csak akkor van MÉG MINDIG bekapcsolva,...
									; ...ha egy RESET után közvetlenül és 20msec-on belül érkezett ez a SZERVIZ-MÓD parancs!!		
		return			; HIBA: nem volt elõtte RESET-parancs, vagy NEM-SZERVIZ-MÓD parancsok jöttek közben, vagy letelt a 20msec idõ!!!!
;....................................		
	banksel	DCC_bank
		btfss	packet_ready		; jött az IRQ-ban már újabb/azonos érvényes paket?
		goto	$-1				; itt várok, amig az IRQ újra összeszed egy teljes parancsot!
;........................................
	banksel	INDF
		call	identity_check_and_refill; "equal_rx"==1, ha azonos. Visszatérve a "BCF packet_room_free" is megtörtént, és INDF-bank van!!	
		movlw	06
		movwf	SVCmode_timer		; most újra feltöltjük a számlálót, mivel a paket-fogadása és ellenõrzése alatt túl sok idõ telhetett el!!
	banksel	DCC_bank	
		btfss	equal_rx			; átugrás, ha AZONOS jött.
		goto	not_the_same_SVC_command
;....................................
	banksel	INDF 
		bsf		serviceMODE			; no és ekkor is (újra?) bekapcsoljuk a SERVICE-MÓD-ot!
; a SERVICE MODE INSTRUCTION PACKET FOR DIRECT MODE parancs formája:	0111CCVV  VVVVVVVV  DDDDDDDD  EEEEEEEE 	(4 bájtos)
;																		  addr		cmd1	  cmd2		cmd3(CHECK)
; ezeket most át kell rendezni úgy, ahogy a CONFIGURATION VARIABLE ACCESS INSTRUCTION LONG FORM parancs fogja elvárni!!
		movfw	cmd2
		movwf	cmd3		; 'DDDD DDDD'--> irandó/ellenõrizendõ byte-adat vagy bit-adat.
		movfw	cmd1
		movwf	cmd2		; 'VVVV VVVV'--> irandó/ellenõrizendõ cella cim-LSB.
		movfw	addr
		andlw	b'00001111'
		iorlw	b'11100000'	; '1110 CCVV'--> CV-mûvelet-választás és cim-MSB-bitek.
		movwf	cmd1
		movlw	03
		movwf	cmd_qty		; imitálás: 5-bájt hosszú parancs jött!			
		call	exec_config_variable; itt a 0.lapon indul, de átmegy az 1.lapon lévõ TÉNYLEGES rutinra!!!!!!!!
		return		
;....................................
not_the_same_SVC_command;............
	banksel	INDF
		bcf		serviceMODE	; HIBA esetén kikapcsoljuk a SERVICE-MÓD-ot!
		return
;ssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssssss
;
;
;
;
;==========================================================================================
;==========================================================================================
;--CMD-MYCOMMANDs CMD-MYCOMMANDs CMD-MYCOMMANDs CMD-MYCOMMANDs CMD-MYCOMMANDs CMD-MYCOMMAND  
;%%%%%CMD-MYCOMMANDs%%% a CSAK-NEKEM-JÖTT PARANCSok szétosztása %%%%%CMD-MYCOMMANDs %%%%%%%
;==========================================================================================
;_______________________________________________________________________________________________________________								
;-------------------------------------------------------;-------------------------------------------------------
;=======================================================;=======================================================
cmd_distrib_if_Operative_addresd;---> ennek a LOCO-nak a SAJÁT OPERATIV (==Decoder vagy Consist) cimére jött a parancs!!!
;								==>> cim-LSB és cim-MSB is azonosak: lehet 1-bájtos cimzés(ekkor cim-MSB==00) vagy lehet 2-bátos a cimzés!!
;
		btfsc	consist_active		; átugrás, ha a Consist-mód nem aktiv.
		bsf		cmd_forConsist_addr	; JELZÉS: ha a Consist-mód aktiv, akkor a parancs a Consist-cimre vonatkozik!!
		nop;.........................
cmd_distrib_@DECONSISonDecod_adr;---> egy DECODER/CONSIST_CONTROL parancs jött ennek a LOCO-nak a SAJÁT Decoder-cimére!!! (000x xxxx) 
cmd_distrib_@FUNC_onDecoder_addr;---------> egy FUNCTION-ONE/-TWO parancs jött ennek a LOCO-nak a SAJÁT Decoder-cimére!!! (10yx xxxx) 
cmd_distrib_@CVcmd_onDecoder_adr;--------> egy CONFIG_VARY_ACCESS parancs jött ennek a LOCO-nak a SAJÁT Decoder-cimére!!! (111x xxxx) 	
;cmd_distribution_ifDecoder_addrd
;cmd_distribution_ifConsist_addrd	; innentõl: a SAJÁT(Decoder vagy Consist) cimre jött parancsok szétosztója!!!
;
		movlw	06
		movwf	SVCmode_timer	; itt is feltöltjük, de csak azért, hogy ne szaladjon el a fenébe a számláló!!!!
		bcf		serviceMODE		; egyéb OPERATION-módba lépéskor ez kötelezõ!!
;
	banksel	INDF
		swapf	cmd1,w		; W= xxxxyyyc 
		lsrf	WREG,w		; W= 0xxxxyyy	; ahol yyy=000...111 => az "instruction-type" mezõ!!
		andlw	07
		brw				; a TELJES  PC-hez[PCH(PCLATH)+PCL] hozzáadja a W aktuális értékét !!	
		goto	exec_decoder.consist_control
		goto	exec_advanced_operation
		goto	exec_speed.dir_bwd
		goto	exec_speed.dir_fwd
		goto	exec_function_one_group
		goto	exec_function_two_group
		goto	exec_feature_expansion
		goto	exec_config_variable 
;___________________________________________________________________________________________________
;---------------------------------------------------------------------------------------------------
unidentified
not_for_this_LOCO
		bsf		fails
;
broadcast_command_extended	; ez itt nem lesz implementálva !
exec_feature_expansion		; itt nem lesz implementálva! BINARY-STATE-CONTROL(long & short) + F13...F20 + F21...F28
		return		;---> Vissza a fõprogramba a "CALL packet_exec" meghivás alá!!
;
;ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
;ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
;
;
;
;======================================================================================================
;"""""""DECODERCNTR""""""""DECODERCNTR"""""""""DECODERCNTR""""""""""DECODERCNTR"""""""DECODERCNTR""""
;""""  DECODERCNTR  ---- DECODER AND CONSIST CONTROL INSTRUCTION feldolgozó rutin ----  DECODERCNTR""
;______________________________________________________________________________________________________
exec_decoder.consist_control
	banksel	INDF
		btfsc	cmd_forConsist_addr	; a valódi Decoder-cimre(CV-1) jött a parancs? Átugrás, ha tényleg a Decoder-cimre jött a parancs. 
		return				; a parancs ENNEK a LOCO-nak a CONSIST-cimére jött----> DECODER/CONSIST-parancsot ITT nem szabad végrehajtani!!!!!!!!
;............................	
		btfsc	cmd1,4		; ez a bit választ: Decoder-control vagy Consist-control.
		goto	exec_consist_control
		goto	exec_decoder_control
;=========================================
exec_decoder_control;........--->4.bit==0 volt!
		decf	cmd_qty,w	; vajjon 3db hosszúságú a parancs?
		btfss	ZERO		; továbbugrás, ha igen.
		goto	dec_ctrl_longer_cmd	; HIBA: több mint 3 hosszú!
;............................
		movfw	cmd1
		andlw	b'00001110'	; vajjon a 3db CCC a "0000 CCCF"-ben== 000-val ?
		btfss	ZERO		; átugrás, ha igen.
		goto	maybe_thisLOCO_ack_request
		btfsc	cmd1,0		; ha az F=0 ebben a parancsban, akkor ez egy SIMA RESET lesz.			
		goto	thisLOCO_decoder_hard_reset	; F=1 esetén!
		goto	thisLOCO_soft_RESET_command	; F=0--> elõször EM-STOP, utána MAIN-INIC !!(mint a broadcast-softRESET parancsban!)
;-----------------------------------------
thisLOCO_decoder_hard_reset
		movlw	LOW(CONSISTadr)	; CONSIST-ADDRESS cime, melyet...
	banksel EECON1
		movwf 	EEADR
	banksel	INDF
		clrw				
CVwr.0	call	eedatwrite	; ...nullázunk hard-reset esetén.
		movlw	00f8		; a GYÁRI CONFIG-BÁJT õrzõhelye.
		call	eedatread_one	; kiolvassuk, és...
		movwf	cv_29		; ...letesszük a RAM-ba, majd...
		movlw	LOW(DECODER_config)	; az igazi CONFIG-BÁJT cime
	banksel EECON1
		movwf 	EEADR
	banksel	INDF		
		movfw	cv_29		; ...a RAM-ból elõ az elõbb odamentett gyári értéket, és...				
CVwr.1	call	eedatwrite	; ...beleirjuk a CONFIG-BÁJT-ba. Közben EEADR továbblépett a CV30-ra...
		clrw	
CVwr.2	call	eedatwrite	; ...aholis nullázzuk az ERROR-bájtot. Közben EEADR továbblépett a CV31-re...
		clrw	
CVwr.3	call	eedatwrite	; ...aholis nullázzuk az INDEX_Hi-bájtot. Közben EEADR továbblépett a CV32-re...
		clrw
CVwr.4	call	eedatwrite	; ...aholis nullázzuk az INDEX_Lo-bájtot is.
		goto	thisLOCO_soft_RESET_command	; elõször EM-STOP, utána MAIN-INIC !!(mint a broadcast-reset parancsban!)	
;-----------------------------------------
maybe_thisLOCO_ack_request
		movfw	cmd1		; CMD1 itt == "0000 xxxx"...
		andlw	b'00001111'	; ...ezért ez nemigen kell.
		xorlw	b'00001111'	; azonos ezzel?
		btfss	ZERO		; átugrás, ha azonos.
		goto	other_decoder_control	; ha nem azonos!
	pagesel	page_11	; a FÕ INIC-ek és CV-RUTINOK az 1. program-memória lapon vannak($0800...).
		call	ackSVCmode	; mindenképpen egy 6msec-os motor-löket!
	pagesel	page_00	; visszatérünk erre az induló-lapra.	
	banksel	INDF
		return		
;=========================================
exec_consist_control;........--->4.bit==1 volt!
		decf	cmd_qty,w	
		decf	WREG,w		; vajjon 4db hosszúságú a parancs?
		btfss	ZERO		; továbbugrás, ha igen.
		goto	cons_ctrl_longer_cmd	; HIBA: több mint 4 hosszú!
;............................
		movlw	LOW(CONSISTadr)	; a CV19 (CONSISTadr) EEPROM-cimét...
	banksel EECON1
		movwf 	EEADR		; ...elõre beirjuk. Akár kell majd, akár nem.
	banksel	INDF
		movfw	cmd1		; CMD1 itt == "0001 CCCC"...
		andlw	b'00001110'	; ...most: W="0000 CCC0"
		xorlw	b'00000010'	; W== "0000 0010" ?--> mivel ez lenne az egyetlen érvényes Consist-Control parancs: CCCC==001X
		btfss	ZERO		; átugrás, ha OK.
		goto	unidentified	; különben: HIBA!
		movfw	cmd2		; ebben van a tényleges CONSIST-cim, a 6...0 biteken!...
		btfsc	WREG,7		; ...de a 7.bitnek nullának kell lennie: ha a 7.bit=1--> NMRA future use!
		goto	unidentified	; különben: HIBA!
		btfsc	cmd1,0		; ez viszont a CONSIST irány-bitjét tartalmazza: 0--> normál irány. Hasonlóan a CV29 "LOCDIR_norm_revd"-bitjéhez!!		
		bsf		WREG,7		; ezzel most a CONSIST-irány--> reverse lett.
CVwr.5	call	eedatwrite	; és most végre W-bõl beirjuk a CV19-be--> a CONSIST DIRECTION/ADDRESS-be!!!...
	pagesel	page_11
		call	refresh_RAM	; ...igy pedig beirjuk a most jött CONSIST-cimet az "Operative_adrLO"-ra és a "consist_active"+"consist_dir"-flagbe!!							
	pagesel	page_00
	banksel	INDF
		return
	
;=========================================
dec_ctrl_longer_cmd		; mint pl. SET-DECODER-FLAGS, SET-ADVANCED-ADDRESSING, stb. De ezek itt nem lesznek implementálva!!
other_decoder_control	; ezek a parancsok itt egyelõre nincsenek implementálva!!
cons_ctrl_longer_cmd	; több mint 4 bájt hosszú.
advanced_op_longer_cmd	; több mint 4 bájt hosszú.
	banksel	INDF
		bsf	fails
		return		;===> visszamegy a fõprogramba a "CALL packet_exec" meghivás alá !!!!!
;
;""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""	
;""""  DECODERCNTR  ---- decoder and consist control instruction rutin vége ----  DECODERCNTR""
;""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""
;
;
;======================================================================================================
;"""""""ADVANCED"""""""""""ADVANCED""""""""""""ADVANCED"""""""""""""ADVANCED""""""""""ADVANCED"""""""
;"""""    ADVANCED  ------- ADVANCED OPERATION INSTRUCTION feldolgozó rutin ------  ADVANCED   """"""
;______________________________________________________________________________________________________
;	A 28-lépéshez történõ át-transzformálás az alábbiak szerint alakul:
;		"d000 0000"-->step28==0 és NORMÁL-STOP, "d000 0001"-->step28==0 és EMERGENCY-STOP, 2-3-->step28==0 és NORMÁL-STOP!
;		4-7-->1.  8-12-->2.  13-16-->3.  17-21-->4.  22-25-->5.  26-29-->6.  30-34-->7.  35-38-->8.  39-43-->9.  44-47-->10.  48-51-->11.
;		52-56-->12.  57-60-->13.  61-65-->14.  66-69-->15.  70-74-->16.  75-78-->17.  79-82-->18.  83-87-->19.  88-91-->20.  92-96-->21.
;		97-100-->22.  101-104-->23.  105-109-->24.  110-113-->25.  114-118-->26.  119-122-->27.  123-127-->28. 
exec_advanced_operation
		decf	cmd_qty,w	
		decfsz	WREG,w		; vajjon 4db hosszúságú a parancs?
		goto	advanced_op_longer_cmd	; HIBA: több mint 4 hosszú!
;............................
		movfw	cmd1		; CMD1 most igy néz ki: "001C CCCC".
		andlw	b'00011111'	; W-ben most: "000C CCCC" lesz.
		xorlw	b'00011111'	; a C CCCC == "1 1111"-el? Mivel ez az egyetlen jelenleg érvényes ADV-OP Sub-Instruction--> 128-speed-step-control!!
		btfss	ZERO		; átugrás, ha OK.
		goto	unidentified	; HIBA: ismeretlen parancs!
;--------------------------->>> MOST PEDIG A 128 LÉPÉST ÁT-TRANSZFORMÁLJUK 28 LÉPÉSRE --------------
		movfw	cmd2		; ebben van az irány-bit, és a 126 lépés!
		andlw	b'01111111'	; nullázom az irány-bitet(7.bit)
		addlw	01			; és még egy kis korrekció, ámde...
		btfsc	WREG,7		; ...vajjon dec128 lett igy? Átugrás, ha nem. 
		addlw	00ff        ; ... de ha 128 lett, akkor visszaállunk 127-re!
		nop    
		movwf	multLSB		; a szorzandó: a sebességlépés (1...127).
		movlw	d'29'		; a szorzó.
		call	multiply_8x8	; [multMSB:multLSB]-ben most= sebességlépés * dec29 van.
		lslf	multLSB,w	; CARY <-- 7.bit
		rlf		multMSB,w	; 0.bit <-- CARY. Ezáltal a [multMSB]-ben = (sebességlépés * 29)/128 van, ami (sebességlépés/4,414) osztást jelent!!!
		addlw	03			; ezáltal lesz: 28-ból 31, 1-bõl 4. De a 0-ból 3! lesz, ezért......
		andlw	b'00011111'
		movwf	cmd1		; ide letároljuk. (3...31)==(00011...11111)
		nop
		andlw	b'00011100'	; vajjon nulla-e az igy kijött (28-lépéses) sebesség?
		btfss	ZERO		; átugrás, ha nulla.
		goto	not_zero_speed_28
;............................
		bcf		cmd1,1
		bcf		cmd1,0		; ......ilyenkor ezt a két bitet törölni kell!, majd...
		movfw	cmd2
		andlw	b'01111110'	; tényleg nulla a 6...1 bitek?--> tehát valamilyen STOP kell?
		btfss	ZERO		; átugrás, ha tényleg nulla.
		goto	not_zero_speed_128	; az eredeti(128-lépéses) sebesség >=2! (és CLR marad a CMD1 1.bitje)
;............................	
		btfsc	cmd2,0		; ...átugrás, ha NORMÁL_STOP kell! (CLR marad a CMD1 1.bitje)
		bsf		cmd1,1		; ...vagy SET ezt a bitet, ha EMERGENCY_STOP kell!
;----------------------------
not_zero_speed_28		
not_zero_speed_128
		btfsc	cmd2,7	; mit is mutat az irány-bit? Átugrás, ha nulla===> hátra-irány. (6.bit CLR marad)
		bsf		cmd1,6	; SET a 6. bitet, ha elõre-irány kell. (a már átrendezett/eltolt SPEED_DIR parancsban a 6.bit jelzi az irányt!)
		bsf		cmd1,7	; és hagyományból ezt is SET. Most már CMD1-ben a 3-bájtos SPEED_DIR-parancs szerinti átrendezett alak van!! És ezzel...
;
;---------------------------->> át-transzformálás vége ----------------- irány + váltás jelzése következik-----------
		call	dir.chg_calling_from_ADV_OP	; ezt az újonnan megirottat kell használni!! 
		nop
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;............................
		movfw	cmd1		; az ÚJ (de már átrendezett) parancsot...
		xorwf	spd.dir_cmd,w	; ...összehasonlitom a jelenleg-érvényes "spd.dir_cmd"-paranccsal(ami szintén átrendezett!).
		btfss	ZERO			; VOLT EGYÁLTALÁN VÁLTOZÁS? Átugrás, ha NEM volt.
		goto	speed_dir_changed_@ADV
		bsf		fails			; HIBA-jelzés a FÕ-PROGRAM számára!
		return				; NINCS VÁLTOZÁS----> akkor itt semmi dolgunk!!
;
;====================================================================				
speed_dir_changed_@ADV
		movfw	cmd1		; végül ezt felveszem, és...
		movwf	spd.dir_cmd	; ... az ÚJ/AKTUÁLIS  SPEED-DIR  érték ebben van megõrizve!!	  Formája: 1-dir-s0-s4---s3-s2-s1-s0
		nop
;-STOP--------- STOP-ok lerendezése ----------------STOP-----
		andlw	b'00011100'	; az 1. sebességlépéstõl megjelenõ sebesség-bitek kimaszkolása (step>=1)
 		btfsc	ZERO		; átugrás, ha valódi sebesség-bájt (4...31, azaz 1...28 sebességlépés) jött, nem pedig STOPs.
		goto	stop_@_ADV	; ezek a bitek nullák, tehát valamelyik STOP-parancs jött--> nullázzuk az ÚJ sebesség-lépés-értéket. 
;............................
		movfw	cmd1
		andlw	b'00011111'	; kimaszkolom a sebesség-biteket
		addlw	00fd		; tulajdonképpen 3-at vonok le, és igy jön ki a 00100 értékhez az 1. sebességlépés (1...28) !!
stop_@_ADV;..................
		movwf	new_speed	; lerakom. "new_speed" most: 1...28 lehet (vagy 0, ha a sebesség nulla) !!
;----------------------------> irány-beállitás + "new-speed" feltöltésnek vége ----------------------- 
;-----------------------------------------------------------------------------------------------------
		movfw	cmd2		; ebben van az irány-bit, és a 126 lépés!
		andlw	b'01111111'
		btfsc	ZERO		; vajjon b'dir-0000000' van a CMD2-ben? Átugrás, ha nem nulla van.
		goto	normal_stop_from_ADV_OP	; ---> 00==valódi 128-lépéses  Normál-Stop parancs!
;............................
		andlw	b'01111110'	; EM-STOP bit kimeszelése.
		btfsc	ZERO		; vajjon b'dir-0000001' van a CMD2-ben? Átugrás, ha nem az van. 
		goto	emSTOP_from_ADV_OP	; ---> 01==valódi 128-lépéses Emergency-Stop parancs!
;............................
		lslf	cmd2,w		; ebben van az irány-bit, és a 126 lépés is---> át-transzformáljuk W-be 4...254 értékké; iránybit eltûnik!
		movwf	new_speed.256	; ide letárolom a fenti mûvelet eredményét---> amely érték 004...254 között lehetséges(speed=1...28)!!
		goto	spd.dir_enter_from_ADV_OP	; ottan folytatjuk!!!! Ott lesz majd RETURN vissza a fõprogramba a "CALL packet_exec" meghivás alá!!
;
;=========================================================================================
;		
;""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""	
;""""""""  ADVANCED  ------ advanced operation instruction rutin vége ------  ADVANCED  """""""
;""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""
;
;
;____________________________________________________________________________________________________
;£££-SPEED+DIR- -SPEED+DIR- -SPEED+DIR- -SPEED+DIR- -SPEED+DIR- -SPEED+DIR- -SPEED+DIR- -SPEED+DIR- 
;££££££-SPEED+DIR---- ez itten a SEBESSÉG és IRÁNY feldolgozási rutinja ----SPEED+DIR- -SPEED+DIR-- 
;______________________________________________________________________________________________________________________
;==================================== sebesség-fõprogram kezdete ======================================================
;............................ végrehajtása átlagosan: 116usec...131usec ideig tart! ...................................
;----------------------------------------------------------------------------------------------------------------------
exec_speed.dir_fwd			; Speed and Direction Instruction for Forward Operation !!
exec_speed.dir_bwd			; Speed and Direction Instruction for Backward Operation !!
	banksel	INDF
		decf    cmd_qty,w	; ha 3db-os a paket, akkor itt most 0-érték lesz!
		btfss   ZERO
		goto    unidentified_spd.dir; nem 3db-os volt a sebesség-parancsnak azonositott paket.
;³³³³³³³³³³³³³³³³³³³³³³³³³³³³££££££££££££££££££££££££££££££
;---------------- megérkezéskor   a   CMD1   igy   néz  ki:      0-1-dir-s0---s4-s3-s2-s1
		swapf	cmd1,w		; most ilyen lesz a W-ben:          s4-s3-s2-s1---0-1-dir-s0
		lsrf	WREG,w		; most meg ilyen a W-ben:            x-s4-s3-s2---s1-0-1-dir  és:  s0-->C
		rlf		cmd1,f		; végsõ alakja pedig a CMD1-ben:    1-dir-s0-s4---s3-s2-s1-s0 <--C-bõl bement az s0
;===========================================================
;
;::::::::::::::::::::::::::::::::::::
;::::::::::::::::::::::::::::::::::::
		btfsc	SHUTTLE_in_progres?	; benne vagyunk a SHUTTLE-folyamatban? Átugrás a folytatáshoz, ha nem.
		return		; ===>> ÁMDE: tart a SHUTTLE-folyamat: ekkor újabb sebesség/irány-parancsot nem fogadhatunk el !!!!
;====woMAGNET=============woMAGNET=======>>>> KILÉPÉS EBBÕL A FOLYAMATBÓL CSAK AZ [F6]-GOMB ÁLTAL TÖRTÉNÕ KIKAPCSOLÁSSAL LEHETSÉGES!!!!!!!!
;========================================>>>> Ekkor az éppen aktuális sebességével és irányával fut tovább a LOCO!!!!
;::::::::::::::::::::::::::::::::::::
;::::::::::::::::::::::::::::::::::::
;
;::::::::::::::::::::::::::::::::::::
;::::::::::::::::::::::::::::::::::::
		btfss	enab.disab_ENGmode	; vajjon a CV49/7. bitjén egyáltalán engedélyezett a MOZDONYVEZETÕ-üzemmód ? Átugrás, ha engedélyezett.
		goto	continue_wNORMAL_speed.dir	; ha nem engedélyezett a CV49/7.-en, akkor simán itt folytatjuk mint NORMÁL üzemelés!!!!
;....................................
		btfss	ENGmode_on.off_byF8	; és vajjon a MOZDONYVEZETÕ-üzemmód be van kapcsolva az [F8] által? Átugrás, ha BEkapcsolva van.
		goto	continue_wNORMAL_speed.dir	; ha viszont az [F8]-cal nincs bekapcsolva, akkor simán itt folytatjuk mint NORMÁL üzemelés!!!!
;::::::::::::::::::::::::::::::::::::::::::::
	pagesel	page_11			; az "exec_speed_fwd.bwd_@EnginMode"-rutin az 1. memória-lapon($0800...) van!!
		call	exec_speed_fwd.bwd_@EnginMode
	pagesel	page_00			; visszatérés erre a 0. lapra.
	banksel	INDF
		return		;===> visszamegy a fõprogramba a "CALL	accel.decel_speed.load_control" meghivás alá !!!!!	
;::::::::::::::::::::::::::::::::::::::::
;::::::::::::::::::::::::::::::::::::::::
;
;===========================================================
;-->>>>Az alábbiakban "normálisan==NEM mozdonyvez-üzemben" mûködik, akár billentyûzetrõl akár forgatógombról érkezett ez a parancs a vezérlõtõl!!
;-----------------------------------------------------------
;---------- irány + irány-váltás jelzése -------------------
continue_wNORMAL_speed.dir; ====> itt folytatódik a NORMÁL!!
dir.chg_calling_from_ADV_OP;--------->>belépés onnan hivva!!
	banksel	INDF
		bsf		actual_dir	; elõzetesen feltételezve: ELÕRE-irány jött !
		btfss	cmd1,6		; az irány-bit helye a parancsban.
		bcf		actual_dir	; ámde mégis: HÁTRA-irány jött!
;....................................
		btfsc	actual_dir
		goto	fwd_dir_command_received	; irány-bit==1----> elõre-irány parancs érkezett.
		goto	bwd_dir_command_received	; irány-bit==0----> hátra-irány parancs érkezett.
fwd_dir_command_received
		btfsc	cmd_forConsist_addr	; a Consist-cimre jött a parancs? Átugrás, ha NEM a Consist-cimre jött a parancs.
		goto	fwd_dir_cmd_in_Consist_Mode	; a Consist-cimre jött, és ekkor persze a Consist-Mode is aktiv már.
fwd_dir_cmd_in_Decoder_Mode
		btfss	LOCDIR_norm.revd	; átugrás, ha 1-es a CV29 config-bájt loco-motor-irányt jelzõ(kiforditó) bitje.
		goto	normal_fwd_dir_cmd	; most: elõre + nem kell kiforditani az irány-portot!
		goto	reverse_fwd_dir_cmd	; most: elõre + ki kell forditani az irány-portot!
fwd_dir_cmd_in_Consist_Mode
		btfss	consist_dir			; átugrás, ha 1-es a "decoder_status" bájt CONSIST-módú loco-motor-irányt jelzõ(kiforditó) bitje.
		goto	normal_fwd_dir_cmd	; most: elõre + nem kell kiforditani az irány-portot!
		goto	reverse_fwd_dir_cmd	; most: elõre + ki kell forditani az irány-portot!
;....................................
bwd_dir_command_received
		btfsc	cmd_forConsist_addr	; a Consist-cimre jött a parancs? Átugrás, ha NEM a Consist-cimre jött a parancs. 
		goto	bwd_dir_cmd_in_Consist_Mode	; a Consist-cimre jött, és ekkor persze a Consist-Mode is aktiv már.
bwd_dir_cmd_in_Decoder_Mode
		btfss	LOCDIR_norm.revd	; átugrás, ha 1-es a CV29 config-bájt loco-motor-irányt jelzõ(kiforditó) bitje.
		goto	normal_bwd_dir_cmd	; most: hátra + nem kell kiforditani az irány-portot!
		goto	reverse_bwd_dir_cmd	; most: hátra + ki kell forditani az irány-portot!
bwd_dir_cmd_in_Consist_Mode
		btfss	consist_dir			; átugrás, ha 1-es a "decoder_status" bájt CONSIST-módú loco-motor-irányt jelzõ(kiforditó) bitje.
		goto	normal_bwd_dir_cmd	; most: hátra + nem kell kiforditani az irány-portot!
		goto	reverse_bwd_dir_cmd	; most: hátra + ki kell forditani az irány-portot!
;....................................
;........................................
normal_fwd_dir_cmd	;---> elõremenet-parancs + NEM-negált-port=0
reverse_bwd_dir_cmd	;---> hátramenet-parancs + negált-port=0
	banksel	locoDIRbank
		btfss	LOCOdirPIN			; a tényleges HARDVERes irány-bit jelenleg---> elõremenet van=1.
		goto	need_direction_change
		goto	no_need_direction_change
;........................................
;........................................
normal_bwd_dir_cmd;---> hátramenet-parancs + NEM-negált-port=1
reverse_fwd_dir_cmd;---> elõremenet-parancs + negált-port=1
	banksel	locoDIRbank
		btfsc	LOCOdirPIN			; a tényleges HARDVERes irány-bit jelenleg---> hátramenet van=0.
		goto	need_direction_change	
		goto	no_need_direction_change
;........................................
;................................
need_direction_change
	banksel	INDF
		bsf		dir_changed	; jelzés, hogy irányt (is) KELL majd váltani !
		decfsz  cmd_qty,w	; ha 3-bájtos a paket, akkor W-ben most 0-érték lesz!
		return				; de ha pl. 4-bájtos a paket(ADVANCED_OPERATION), akkor visszamegy a hivóhoz!!!!
		goto	continue_speed.dir
;................................
no_need_direction_change
	banksel	INDF
		bcf		dir_changed	; jelzés, hogy irányt NEM KELL majd váltani !
		decfsz  cmd_qty,w	; ha 3-bájtos a paket, akkor W-ben most 0-érték lesz!
		return				; de ha pl. 4-bájtos a paket(ADVANCED_OPERATION), akkor visszamegy a hivóhoz!!!!
		goto	continue_speed.dir
;................................
;------------------------------------
continue_speed.dir;------------------
;		
;------------ vizsgálat: 14-lépéses? => ha IGEN: lámpakezelés és s0 nullázása -------------
		nop
		btfss  FL_loc_sped.func	; ugrás, ha 28 sebességlépéses == NEM ITT kapcsoljuk a lámpákat !(hanem a FUNCTION-ONE csoportban)
		call   lamps_14step	; 14-lépéses esetén itt kapcsolom a lámpákat, és nullázom a 0.sebességbitet!!
		nop			
;------------ az új parancs most már "régivé" válik --------------------
		movfw	cmd1		; az ÚJ (de már átrendezett) parancsot...
		xorwf	spd.dir_cmd,w	; ...összehasonlitom a jelenleg-érvényes "spd.dir_cmd"-paranccsal(ami szintén átrendezett!).
		btfss	ZERO			; VOLT EGYÁLTALÁN VÁLTOZÁS? Átugrás, ha NEM volt.
		goto	speed_dir_changed
;................................
		return				; NINCS VÁLTOZÁS----> akkor itt semmi dolgunk!!
;
;====================================================================				
speed_dir_changed
		movfw	cmd1		; végül ezt felveszem, és...
		movwf	spd.dir_cmd	; ... az ÚJ/AKTUÁLIS  SPEED-DIR  érték ebben van megõrizve!!	  Formája: 1-dir-s0-s4---s3-s2-s1-s0
;
;ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß**kontakt**kontakt**kontakt**kontakt****************
		btfss	en_contactFAILtreat
		goto	NO_contactFAILtreatment_@spd.dir
;....................................
		movlw	LOW(EPROMadres_for_contactFAIL)
		call	eedatread_one		; kiolvassuk az aktuális sebesség/irány-adat tárolási címét W-be,...
	banksel EECON1
		movwf  	EEADR				; ...amit ide beírunk(kezdetben ez az érték: #D4==CV213).
	banksel	INDF
		movfw	spd.dir_cmd			; az éppen most vett sebesség/irány-adatot pedig...	
CVwr.sp	call	eedatwrite			; ...megõrizzük itt annak tárolási EEPROM-cellájában(sín-kontaktus-hiba esetére)!!!!
;....................................
NO_contactFAILtreatment_@spd.dir;....
		nop
;ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß**kontakt**kontakt**kontakt**kontakt****************
;
;-STOP--------- STOP-ok lerendezése ----------------STOP-----
		movfw	spd.dir_cmd		; ebben már az ÚJ/AKTUÁLIS  SPEED-DIR  értéke van az alsó 5 biten!		
		andlw	b'00011100'	; az 1. sebességlépéstõl megjelenõ sebesség-bitek kimaszkolása (step>=1)
 		btfss	ZERO		; ugrás, ha ezek a bitek nullák, tehát valamelyik STOP-parancs jött!
		goto	no_STOP		; ugrás, ha valódi sebesség-bájt (4...31, azaz 1...28 sebességlépés) jött, nem pedig STOPs
;----------------------------
		btfss	spd.dir_cmd,1	; ugrás az EMERGENCY-STOP végrehajtáshoz !
		goto	normal_stop	; szépen lassulva állunk majd meg! (vagy már állunk is!!) 
		goto	em_STOP		; AZONNAL NULLÁt ir a CCPR1L-be és a CCP1CON<5:4> bitjére!!!! (irányváltást nem vesz figyelembe!)...
							; ...és az átirásokat is megteszi!  [onnan RETURN]
; Node bazzgi: az ÉN vezérlõmtõl ide sosem érkezhet ilyen "saját-cimre-szóló EM-STOP parancs"! Mivel a vezérlõm csak "BROADCAST-EM-STOP"-ot ad ki!!
;;;;;;;;;;;;;;;NONO!!---> debizony-hogy-érkezhet: a 128-as sebesség-parancsból(Advanced Operation!)!!!
;
ENTERfromCONTACTerr_TREATspd.dir;====>> beugrás a kontaktus-hiba lekezelésére, illetve egyébkéntis MINDÍG!!!!!!!!
no_STOP	;------------ tényleges sebességlépés és ennek 256-ra át-normalizált számitása -----------------------
; ====>	az alábbi ("new_speed"-->"new_speed.256")-átalakítás EBBEN A DEKÓDERBEN azért ilyen bonyolult, mert különben... 
; 		...az azonos "target_mV"-tal rendelkezõ(vagyis azonos SEBESSÉGÛ) hármas csoportokon belül(1-2,3-4-5,7-8-9,.....,24-25-26,27-28)...
; 		...eltérõ felgyorsulási/lelassulási idõk(és hosszak) lennének!!!!
		movlw	HIGH(speed.256_tabla)	; ==#0F--> mivel a táblázat most a $0FD0 címen van a program-memóriában.
		movwf	FSR1H
		clrf	divendMSB		; az osztandó HI-bájtja.
		movfw	spd.dir_cmd		; ebben már az ÚJ/AKTUÁLIS  SPEED-DIR  értéke van az alsó 5 biten!	
		andlw	b'00011111'		; kimaszkolom a sebesség-biteket
		addlw	00fd			; tulajdonképpen 3-at vonok le, és igy jön ki a 00100 értékhez az 1. sebességlépés (1...28) !!
		movwf	new_speed		; lerakom. "new_speed" most már csak: 1...28 lehet!! 
		movwf	divendLSB		; ide is: ez lesz az osztandó LO-bájtja.
		movlw	03				; az osztó.
		call	divide_16by8	; OSZTÁS: eredmény(0 ... 9) a W-ben és a "divendLSB"-ben lesz, ami azonos címen van a "multLSB"-vel!
		movlw	03				; ez most a szorzó lesz, miközben a szorzandó már a "multLSB"-ben van a fenti osztás után.
		call	multiply_8x8	; SZORZÁS: eredmény(0-3-6-9-12-15-18-21-24-27) csak a "multLSB"-ben!
		movfw	multLSB
		btfsc	ZERO			; átugrás ha a fenti szorzás eredménye nagyobb nullánál.
		incf	WREG,w			; nulla esetén viszont most ==1 lesz a W-ben, így végül: W= 1-3-6-9-12-15-18-21-24-27 lehet!!
		addlw	LOW(speed.256_tabla)
		movwf	FSR1L			; ezáltal FSR1H/L a [$0FD0 + (1,3,6 ... 21,24,27)] címre mutat.
		moviw	0[INDF1]		; ...és kiolvassuk az adott sebességlépéshez(1...28) tartozó 256-ra normalizált értéket(5...255),...
		movwf	new_speed.256	; amit ide letárolunk---> amely érték 005...255 között lehetséges(speed=1...28)!!
; a FENTIEKBEN az általában használt 28db sebesség-lépést 10 darabra redukáltuk, mivel ennek a LOCO-nak a végsebessége csak 25 km/óra!!!!
;--------------------------------------------------------------------------------------------------------------
spd.dir_enter_from_ADV_OP;-->> belépéskor a CMD1-ben: 1-dir-0-s4---s3-s2-s1-s0 !! És 4...254 sebességlépés betöltve már a "new_speed.256"-ba!!
;----------------------------------------
;................................
		btfss	dir_changed		; kell irányváltás? Átugrás, ha igen.
		goto	finish_exec_speed.dir
;................................
		movfw	new_speed.256	; újra felvesszük, és...
		movwf	new_speed.256_@dirchg	; ...ide átrakjuk--> irányváltás UTÁN ez lesz az ÚJ sebesség-célérték!...
		clrf	new_speed.256	; ...ugyanakkor elõször nullára kell lelassitani!!			
finish_exec_speed.dir;...........
		call	calculate_target_mV	; kellenek ezek IDE ???? NANÁ!!!!!!!!
		call	speed.load_control_byPDFF	; kellenek ezek IDE ???? DE MÉG MENNYIRE!!!!!!!!
		return				;===> visszamegy a fõprogramba a "CALL packet_exec" meghivás alá !!!!!
;
;=========================================================================================
;_________________________________________________________________________________________
normal_stop
normal_stop_from_ADV_OP
		clrf	new_speed		; nullázni az ÚJ sebességlépést.
		clrf	new_speed.256	; ezt is, mert majd ide kell -- SZÉPEN -- lelassitani!
		clrf	new_speed.256_@dirchg	; hogy egy esetleges irányváltási igény esetén is állva maradjon!
;		clrf	step_cntr.256	; ezt EKKOR NEM!!!!---> mert ez a lelassulási lépés-számláló.
;................................
		goto	finish_exec_speed.dir
;
;==========================================================================================
; EMERGENCY - STOP....EMERGENCY - STOP....EMERGENCY - STOP....EMERGENCY - STOP....EMERGENCY
;==========================================================================================
em_STOP
broadcast_em_STOP;----> EZ az igazi itt használatos "EM-STOP"!!!!!!----> Az ÉN vezérlõm EZT adja ki!!!!!!!!
thisLOCO_em_STOP
emSTOP_by_pktTO
emSTOP_from_ADV_OP
		clrf	new_speed		; nullázni az ÚJ sebességlépést.
		clrf	new_speed.256	; ezt is, mert ide kell -- AZONNAL -- lelassitani!
		clrf	new_speed.256_@dirchg	; meg még ezt is.
		clrf	step_cntr.256	; ezáltal fog -- AZONNAL -- leállni!!
;................................
		goto	finish_exec_speed.dir
;
;==========================================================================================
; EMERGENCY - STOP....EMERGENCY - STOP....EMERGENCY - STOP....EMERGENCY - STOP....EMERGENCY
;==========================================================================================
;------------------------------------------------------------------------------------------
;
;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;L14---L14---L14---L14---L14---L14
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
lamps_14step
		nop			; ez nincs elkészitve!!
		return
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;L14---L14---L14---L14---L14---L14
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;	
;
;
;UUUUUUUUUUUUUUUUUUUUUUUUUUUUUUUUU
;UUUUUUUUUUUUUUUUUUUUUUUUUUUUUUUUU
unidentified_spd.dir
		bsf		fails
		return
;uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
;uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu
;
;
;=========================================================================================
;========================== --- IRÁNYVÁLTÁS --- ==========================================
;=========================================================================================
;
adjust_direction;----- irányt váltó rutin (csak ha a PWM(MSB/LSB)==NULLA !)------> ez a beugrás az REGULARLY ACCELERATION/DECELERATION-bõl jön!!	
;---------------------------- elõször is: ÁLLÁS-VIZSLATÁS, méghozzá a W-tartalmának megõrzésével!
	banksel	motorPWMbank
		movf	motorPWMduty,f	; NULLA a PWM értéke ??
		btfss	ZERO		; átugrás, ha NULLA a PWM(MSB)-KITÖLTÉS !!!!
		goto	not_still_stop	;---> különben NEM válthatunk irányt !!!!
		btfsc	motorPWMctrl,5	;átugrás, ha az 5.bit==0.
		goto	not_still_stop	;---> különben NEM válthatunk irányt !!!!
		btfsc	motorPWMctrl,4	;átugrás, ha a 4.bit is==0.
		goto	not_still_stop	;---> különben NEM válthatunk irányt !!!!
		goto	loco_already_in_stop; ---> CSAK akkor váltunk irányt, ha NULLA a PWM(LSB)-KITÖLTÉS is !!!!
not_still_stop;......................	
	banksel	INDF
		return		; különben NEM válthatunk irányt !!!!
;----------------------------------------
loco_already_in_stop;-----------> CSAK MOST válthatunk ténylegesen irányt!
	banksel	INDF
		btfsc	actual_dir
		goto	need_forward_direction	; irány-bit==1----> elõre-irány kell.
		goto	need_backward_direction	; irány-bit==0----> hátra-irány kell.
;::::::::::::::::::::::::::::::::::::::::
need_forward_direction;..........most az eddigi HÁTRA-irányból vált át ELÕRE-irányra!!!!
need_forward_direction_fromENG;..............
need_forward_direction_fromSH;...............
		btfsc	MAIN_ON.OFFbyDCC			; FÕlámpák BEkapcsolva voltak a jelenleg érvényes parancs szerint? Átugrás, ha KIkapcsolva voltak.	
		call	MainLampsOFF_before_change	; a bekapcsolt FÕlámpákat HARDVER-IRÁNYVÁLTÁS elõtt kikapcsolni by FADE-OFF!! Ez ~1sec-ig tart!!!!
		btfss	MAIN_ON.OFFbyDCC			; FÕlámpák BEkapcsolva voltak a jelenleg érvényes parancs szerint? Átugrás, ha BEkapcsolva voltak.
		call	wait_1.0sec_before_change	; ha viszont nem kellett kikapcsolni a FÕlámpákat, akkor ez az 1,0sec-os sima várakozás szükséges!! 
;							; a fenti BÁRMELYIK 1,0sec várakozás alatt a sofõr csak megfordul ELÕRE a kabinban!
		call	change_dir_forFORWARD_byHARDVER	; HW-átváltom az irányt/FÕlámpákat ELÕRE-re! CONSIST figyelembevéve.
;
		call	wait_0.5sec_after_change	; irányváltás után elõször 0,5sec-ot kivárok: ezalatt egyik lámpa sem világít!
;
		btfsc	MAIN_ON.OFFbyDCC			; FÕlámpák BEkapcsolva voltak a jelenleg érvényes parancs szerint? Átugrás, ha KIkapcsolva voltak.	
		call	MainLampsON_after_change	; ámde ha bekapcsolva voltak, akkor irányváltás után visszakapcsoljuk by FADE-ON!! Ez ~1sec-ig tart!!!!
		call	wait_1.0sec_after_change	; irányváltás után még 1,0sec-ot kivárok: ezalatt világitanak FÕlámpák, ha!	
		btfss	MAIN_ON.OFFbyDCC			; ha az elõzõ --1sec-ig tartó-- FÕfények-visszakapcsolás megtörtént, akkor az alábbit átugorjuk!!
		call	wait_1.0sec_after_change	; aztán még 1,0sec kivárás/vagy nem: így összesen MINDÍG 3,5sec várakozás van irányváltáskor!!!!!!!!
;
		call	FINISH_dir_change			; befejezésként: áttöltések/nullázások!	
		return			; Vissza az "accel.decel_speed.load_control"-rutinba, ahol majd ténylegesen megindul ELÕRE!!!!!!!!
;::::::::::::::::::::::::::::::::::::::::
need_backward_direction;.........most az eddigi ELÕRE-irányból vált át HÁTRA-irányra!!!!
need_backward_direction_fromENG;.............
need_backward_direction_fromSH;..............
		btfsc	MAIN_ON.OFFbyDCC			; FÕlámpák BEkapcsolva voltak a jelenleg érvényes parancs szerint? Átugrás, ha KIkapcsolva voltak.	
		call	MainLampsOFF_before_change	; a bekapcsolt FÕlámpákat HARDVER-IRÁNYVÁLTÁS elõtt kikapcsolni by FADE-OFF!! Ez ~1sec-ig tart!!!!
		btfss	MAIN_ON.OFFbyDCC			; FÕlámpák BEkapcsolva voltak a jelenleg érvényes parancs szerint? Átugrás, ha BEkapcsolva voltak.
		call	wait_1.0sec_before_change	; ha viszont nem kellett kikapcsolni a FÕlámpákat, akkor ez az 1,0sec-os sima várakozás szükséges!! 
;							; a fenti BÁRMELYIK 1,0sec várakozás alatt a sofõr csak megfordul HÁTRA a kabinban!	
		call	change_dir_forBACKWARD_byHARDVER; HW-átváltom az irányt/FÕlámpákat HÁTRA-ra! CONSIST figyelembevéve.
;
		call	wait_0.5sec_after_change	; irányváltás után elõször 0,5sec-ot kivárok: ezalatt egyik lámpa sem világít!
;
		btfsc	MAIN_ON.OFFbyDCC			; FÕlámpák BEkapcsolva voltak a jelenleg érvényes parancs szerint? Átugrás, ha KIkapcsolva voltak.	
		call	MainLampsON_after_change	; ámde ha bekapcsolva voltak, akkor irányváltás után visszakapcsoljuk by FADE-ON!! Ez ~1sec-ig tart!!!!
		call	wait_1.0sec_after_change	; irányváltás után még 1,0sec-ot kivárok: ezalatt világitanak FÕlámpák, ha!		
		btfss	MAIN_ON.OFFbyDCC			; ha az elõzõ --1sec-ig tartó-- FÕfények-visszakapcsolás megtörtént, akkor az alábbit átugorjuk!!
		call	wait_1.0sec_after_change	; aztán még 1,0sec kivárás/vagy nem: így összesen MINDÍG 3,5sec várakozás van irányváltáskor!!!!!!!!
;
		call	FINISH_dir_change			; befejezésként: áttöltések/nullázások!		
		return			; Vissza az "accel.decel_speed.load_control"-rutinba, ahol majd ténylegesen megindul HÁTRA!!!!!!!!
;========================================
;
;?????????????????????????????????????????????????????????????????
;**************** irányváltás-szubrutinok ************************
;?????????????????????????????????????????????????????????????????
;====================================
change_dir_forFORWARD_byHARDVER;.....
		btfsc	cmd_forConsist_addr	; a Consist-cimre jött a parancs? Átugrás, ha NEM a Consist-cimre jött a parancs.
		goto	fwd_in_Consist_Mode	; a Consist-cimre jött, és ekkor persze a Consist-Mode is aktiv már.
fwd_in_Decoder_Mode;.................
		btfss	LOCDIR_norm.revd; átugrás, ha 1-es a CV29 config-bájt loco-motor-irányt jelzõ(kiforditó) bitje.
		goto	forward_normal	; most: elõre-váltás + nem kell kiforditani az irány-portot!		RETURN majd onnan!!!!
		goto	forward_reverse	; most: elõre-váltás + ki kell forditani az irány-portot!			RETURN majd onnan!!!!
fwd_in_Consist_Mode;.............
		btfss	consist_dir		; átugrás, ha 1-es a "decoder_status" bájt CONSIST-módú loco-motor-irányt jelzõ(kiforditó) bitje.
		goto	forward_normal	; most: elõre-váltás + nem kell kiforditani az irány-portot!		RETURN majd onnan!!!!
		goto	forward_reverse	; most: elõre-váltás + ki kell forditani az irány-portot!			RETURN majd onnan!!!!
;--------------------------------
;................................
forward_normal	;---> elõremenet+NEM-negált-port=0
backward_reverse;---> hátramenet+negált-port=0
forward_normal_fromBLINKY
	banksel	locoDIRbank	
		bsf		LOCOdirPIN	; elõremenetre váltás + NEM-negált-port=0; hátramenet+negált-port=0.
	banksel	INDF
		return 		
;====================================
change_dir_forBACKWARD_byHARDVER;....
		btfsc	cmd_forConsist_addr	; a Consist-cimre jött a parancs? Átugrás, ha NEM a Consist-cimre jött a parancs. 
		goto	bwd_in_Consist_Mode	; a Consist-cimre jött, és ekkor persze a Consist-Mode is aktiv már.
bwd_in_Decoder_Mode;.................
		btfss	LOCDIR_norm.revd; átugrás, ha 1-es a CV29 config-bájt loco-motor-irányt jelzõ(kiforditó) bitje.
		goto	backward_normal	; most: hátra-váltás + nem kell kiforditani az irány-portot!
		goto	backward_reverse; most: hátra-váltás + ki kell forditani az irány-portot!
bwd_in_Consist_Mode;.............
		btfss	consist_dir		; átugrás, ha 1-es a "decoder_status" bájt CONSIST-módú loco-motor-irányt jelzõ(kiforditó) bitje.
		goto	backward_normal	; most: hátra-váltás + nem kell kiforditani az irány-portot!
		goto	backward_reverse; most: hátra-váltás + ki kell forditani az irány-portot!		
;--------------------------------
;................................
backward_normal;---> hátramenet+NEM-negált-port=1
forward_reverse;---> elõremenet+negált-port=1
backward_normal_fromBLINKY		
	banksel	locoDIRbank
		bcf		LOCOdirPIN	; hátramenetre váltás + NEM-negált-port=1; elõremenet+negált-port=1
	banksel	INDF			
		return				
;====================================
;====================================		
FINISH_dir_change
		movfw	new_speed.256_@dirchg; --->az ÚJ sebesség-célérték, ha volt irányváltás. Nulla, ha nincs irányváltás, illetve NORMÁL-STOP esetén!
		movwf	new_speed.256	; és azt áttöltöm ide a lelassitás+irányváltást követõ ÚJRA-felgyorsitáshoz(vagy állva-maradáshoz)!!
		bcf		dir_changed		; NAGYON FONTOS: törölni kell, hogy ide újra CSAK egy új "speed/dir"-irányváltó parancs vétele után jöjjön!!!!
		clrf	new_speed.256_@dirchg	; FONTOS: enélkül nulla-sebességes irányváltás esetén állandóan újra elindult!!!!
	banksel	DCC_bank
		clrf	main_cntr.4msec	; ajánlatos ezt is nullázni.
		clrf	packet_status	; új vétel elölrõl indul...
		bcf		pkt_room_free	; ...és lehet új vétel...
		bcf		equal_rx		; ...nomeg nem-azonos lesz.
	banksel	INDF
		return 
;
;========================================
;
;
;====================================
;====================================
MainLampsON_after_change;------------
		bcf		SlowFadeOFF_active	; biztonságból ezt töröljük.
		bsf		SlowFadeON_active	; igy jelezzük, hogy lágy-BEkapcsolási effektusra van szükség!!
		clrf	SlowFade_cntr		; a számlálót pedig alapra állitjuk.
		clrf	effect_cntr			; nullázni kell a "SlowFadeON.OFF_fromDirChg" folyamat meghívásához!
new_FADE.ON_cycle;:::::::::::::::::::
	banksel	DCC_bank
		clrf	main_cntr.4msec		; minden 4msec-os ciklus kezdetekor ezt nullázzuk. Ez majd minden 44usec-ban lépik felfelé az IRQ-ban!
wait_for_4msec_@ON;..................
		movlw	main_cntr.4msec_limit	; számláló limitértéke ==dec91---> 91 * 44usec = 4,004 msec.
		subwf	main_cntr.4msec,w	; W= f-w= (main_cntr.4msec - dec91).
		btfss	CARY				; elérte a határt? Átugrás, ha elérte/átlépte.
		goto	wait_for_4msec_@ON	; nem érte el: igy csak várakozunk a 4msec letelésére.
;....................................
	banksel	INDF
		incf	effect_cntr,f		; ezt a számlálót 4 msec-onként léptetni kell a "SlowFadeON.OFF_fromDirChg" folyamat számára! 
		call	SlowFadeON.OFF_fromDirChg	; minden 4msec letelte után meghívjuk az EFFEKT-ben lévõ "SlowFadeON" rutint!! 
		btfsc	SlowFadeON_active	; átugrás, ha megtörtént a teljes FADE-ON folyamat--> ami kb. 1 másodpercig tartott!
		goto	new_FADE.ON_cycle	; ÁMDE: még tart a FADE-ON folyamat.
;::::::::::::::::::::::::::::::::::::
		return
;====================================
MainLampsOFF_before_change;----------
		bcf		SlowFadeON_active	; biztonságból ezt töröljük.
		bsf		SlowFadeOFF_active	; igy jelezzük, hogy lágy-KIkapcsolási effektusra van szükség!!
		clrf	SlowFade_cntr		; a számlálót pedig alapra állitjuk.
		clrf	effect_cntr			; nullázni kell a "SlowFadeON.OFF_fromDirChg" folyamat meghívásához!
new_FADE.OFF_cycle;::::::::::::::::::
	banksel	DCC_bank
		clrf	main_cntr.4msec		; minden 4msec-os ciklus kezdetekor ezt nullázzuk. Ez majd minden 44usec-ban lépik felfelé az IRQ-ban!
wait_for_4msec_@OFF;.................
		movlw	main_cntr.4msec_limit	; számláló limitértéke ==dec91---> 91 * 44usec = 4,004 msec.
		subwf	main_cntr.4msec,w	; W= f-w= (main_cntr.4msec - dec91).
		btfss	CARY				; elérte a határt? Átugrás, ha elérte/átlépte.
		goto	wait_for_4msec_@OFF	; nem érte el: igy csak várakozunk a 4msec letelésére.
;....................................
	banksel	INDF
		incf	effect_cntr,f		; ezt a számlálót 4 msec-onként léptetni kell a "SlowFadeON.OFF_fromDirChg" folyamat számára! 
		call	SlowFadeON.OFF_fromDirChg	; minden 4msec letelte után meghívjuk az EFFEKT-ben lévõ "SlowFadeOFF" rutint!! 
		btfsc	SlowFadeOFF_active	; átugrás, ha megtörtént a teljes FADE-OFF folyamat--> ami kb. 1 másodpercig tartott!
		goto	new_FADE.OFF_cycle	; ÁMDE: még tart a FADE-OFF folyamat.
;::::::::::::::::::::::::::::::::::::
		return
;====================================
;
;
;================================
wait_1.0sec_before_change;.......
wait_1.0sec_after_change;........
		movlw	d'100'			; kb. 1,0 másodperces...
		movf	new_speed.256_@dirchg,f	
		btfss	ZERO			; vajjon nulla van ebben? Vagyis NORMÁL-STOP-ból juthattunk ide? Átugrás, ha IGEN!!
		call	enter_to_delay	; ...idõhúzás-várakozás a lámpák átkapcsolása elõtt! NORMÁL-STOP esetén ez kimarad.	
		return
;================================
wait_2.5sec_before_change;.......
wait_2.5sec_after_change;........
		movlw	d'250'			; kb. 2,5 másodperces...
		movf	new_speed.256_@dirchg,f	
		btfss	ZERO			; vajjon nulla van ebben? Vagyis NORMÁL-STOP-ból juthattunk ide? Átugrás, ha IGEN!!
		call	enter_to_delay	; ...idõhúzás-várakozás az esetleges újabb ellenirányú elindulás elõtt! NORMÁL-STOP esetén ez is kimarad.
		return
;================================
;================================
wait_0.5sec_after_change;........
		movlw	d'050'			; kb. 0,5 másodperces...
		call	enter_to_delay	; ...idõhúzás-várakozás az esetleges újabb ellenirányú elindulás elõtt!
		return
;
;?????????????????????????????????????????????????????????????????
;**************** irányváltás-szubrutinok VÉGE *******************
;?????????????????????????????????????????????????????????????????
;
;=======================================================================================
;
;==========================================================================================
;~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ -IRÁNY vége- ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~	
;==========================================================================================	
;
;~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
;££££££-SPEED+DIR---- ez itten a SEBESSÉG és IRÁNY feldolgozásának a vége ----SPEED+DIR- -SPEED+DIR- 
;÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷
;
;
;
;
;==============================================================================================
;--LAMP+FUNCTION-ONE LAMP+FUNCTION-ONE LAMP+FUNCTION-ONE LAMP+FUNCTION-ONE LAMP+FUNCTION-ONE- 
;--LAMP+FUNCTION-ONE --ez itt a LÁMPA és a FUNCTION-ONE group végrehajtása--LAMP+FUNCTION-ONE
;______________________________________________________________________________________________
; NAMOST: ez a rutin a PORT-A/(PORT-B)/PORT-C összesen 18db bitjébõl csak 6db-ot kezel le, mert a "FUNCTION-ONE" parancs csak 5 bitet tartalmaz.
; EZEK: LÁMPA-bit(de ez kettõt vezérelhet), + F4-F3-F2-F1 bitek. Igy néz ki a bejövõ parancs a CMD1-en:  100-FL--F4-F3-F2-F1
; A portok további 6db bitjét (esetlegesen) a "FUNCTION-TWO" parancs 8db bitje kezelheti(-né) le.
; Idejut ám CONSIST-ra cimzett esetén is!!!!!!!!
;... végrehajtása átlagosan: 91usec(ha nem ÚJ parancs)...322usec(ha ÚJ parancs) ideig tart! ...
;==============================================================================================
exec_function_one_group;--------- Function Group One Instruction !!  Ez tartalmazza a FÕlámpák ki/be-kapcsolóját is !!
		nop
		movfw	TMR0
		btfsc	real_RND_number	; beállt már a valódi-véletlen-kezdõérték a "random" számára? Átugrás, ha még nem.
		goto	contFUNCTIONone	; már beállitva lett: akkor ezzel már semmit sem kell tenni!
;................................
		movwf	random			; még nem: akkor most állitjuk be--> valódi véletlen lesz, mivel az elsõ FUNCTION-ONE-parancs bármikor jöhet!...		
		bsf		real_RND_number	; ...és ezt a tényt ilymódon jelezzük is!		
;________________________________
contFUNCTIONone;-----------------
	banksel	INDF
		decf	cmd_qty,w		; ha 3db-os a paket, akkor itt most 0-érték lesz!
		btfss	ZERO
		goto	unidentified
		lslf	cmd1,f
		lslf	cmd1,f			; CMD_1 ÁTALAKÍTVA=>  0-FL-F4-F3----F2-F1-Lrr/Llft-Lfw/Lrht, ahol most még: Lrr/Llft=Lfw/Lrht=0 !!!
		btfss	cmd1,6			; akkor most bekap vagy kikap a lámpát? Átugrás, ha bekap.		
		goto	lamp_ready		; elugrás, mert a lámpát(-kat) most kioltani kell!
;ha felkapcsolás kell:.................	
		bsf		cmd1,0		; EZ A KÉT UTASITÁS CSAK AZ Sr.-2 és MZ-1420 LOCOBAN KELL (és ezután már a TÖBBIben is!!??!!),...
		bsf		cmd1,1		;  ...MERT OTT HARDVERESEN ÁLLITÓDIK AZ ELÕRE/HÁTRA (MZ-1420: jobb/bal) LÁMPA-VÁLTÁS!!
;..........ha nem-Sr2/MZ1420............az alábbiak meg csak úgy itt maradhatnak; nem zavarnak.	
		btfss	actual_dir		; ; melyik irány volt érvényes jelenleg? Átugrás, ha az elõre-irány.
		goto	rr_lamp
		bsf		cmd1,0			; front-lámpát most bekapcsolni!
		goto	lamp_ready
rr_lamp	bsf		cmd1,1			; hátra-lámpát bekapcsolni most!
lamp_ready;.......step14 esetleg?......	
		btfsc	FL_loc_sped.func	; ugrás, ha 14 sebességlépéses == NEM ITT kapcsoljuk a lámpákat !
		goto	lamp_inFUNC
		bcf		cmd1,0			; nullázom a lámpa-váltás-igényt jelzõ biteket, mert most a lámpák nem itt, hanem...
		bcf		cmd1,1			; ...a dir+sebesség parancsban lesznek állitva (14 sebességlépés van)
lamp_inFUNC;......Consist-cimre jött?.........
		btfss	cmd_forConsist_addr	; vajjon Consist-cimre jött ez a parancs? Átugrás, ha IGEN!
		goto	lamp_func_@Decoder_addrd	; különben: Decoder-cimzés esetén--> simán tovább! Igy Decoder-cimzésnél minden változatlan!
;................................
		movlw	LOW(consADRfunc_8_1); a Consist-cimre engedélyezett FUNKCIÓK bitmintája(CV21) van itten: ha bit=1--> enabled.
		call	eedatread_one
		andlw	b'00001111'		; kimeszeljük az Fc8...Fc5 biteket.
		lslf	WREG,w
		lslf	WREG,w			; W-ben most: 0-0-Fc4-Fc3-Fc2-Fc1-0-0  van.
		movwf	akku1			; ideiglenesen eltesszük.
		movlw	LOW(consADRfunc_12_9.rL_fL); a csak-Consist-cimre engedélyezett FUNKCIÓK+LÁMPÁK(CV22) bitmintája van itten: ha bit=1--> enabled.
		call	eedatread_one
		andlw	b'00000011'		; kimeszeljük az Fc12...Fc9 biteket.
		iorwf	akku1,w			; W-ben most: 0-0-Fc4-Fc3-Fc2-Fc1-Lrrc-Lfwc  van,...
		bsf		WREG,7
		bsf		WREG,6			; ...most pedig W-ben: 1-1-Fc4-Fc3-Fc2-Fc1-Lrrc-Lfwc  lett.
		andwf	cmd1,f			; CMD1-ben most: ami CV21/22-ben engedélyezett--> CMD1-ben megmarad. Ami CV21/22-ben =0--> CMD1-ben törlõdik!!
		xorlw	b'11111111'		; W= 0-0-NEGÁLT(Fc4-Fc3-Fc2-Fc1-Lrrc-Lfwc)-->a 7./6.bit==00, hogy FL-biten is az ÚJ parancs érvényesüljön!!
		andwf	FL.FX_cmd,w		; W-ben most: ami CV21/22-ben engedélyezett(+7./6.bitek)--> itt törlõdik. Ami CV21/22-ben =0--> itt megmarad!!
		iorwf	cmd1,f		; végül CMD1-ben: ami CV21/22-ben engedélyezett(=1)[+7./6.bit] ====> CMD1-ben az ÚJ(Consist) parancs szerinti lesz!!!!
;		; Ami pedig CV21/22-ben nem engedélyezett(=0) ====> CMD1-ben a régi(jelenleg is aktuális) "FL.FX_cmd" szerint változatlanul megmarad!!!!
							; fentiek érvényesek, akár ==0, akár ==1 voltak a szóbanforgó bitek!!!!!!!!
lamp_func_@Decoder_addrd;.....................
		movfw	cmd1
		xorwf	FL.FX_cmd,w		; összehasonlitás a jelenleg-érvényes FL.FX-paranccsal.
		btfss	ZERO			; VOLT EGYÁLTALÁN VÁLTOZÁS? Átugrás, ha NEM volt.
		goto	func_one_grp_changed
		bsf		fails			; HIBA-jelzés a FÕ-PROGRAM számára!
		return				; NINCS VÁLTOZÁS----> akkor itt semmi dolgunk!!
;................................
;__________________________________________________________________________
func_one_grp_changed;;;;;;;;;;;;;
		movwf	changed_FL.FX	; változottak eltárolva: ==1 lesz az a bit(FL/FX-hely), ahol változás történt az ÚJ PARANCS szerint.
		movfw	cmd1
		movwf	FL.FX_cmd		; az ÚJ/AKTUÁLIS  FL+F1...F4  PARANCS-érték ebben van megõrizve!!  Formája: 0-FL-F4-F3---F2-F1-Lrr-Lfw 
;
;ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß**kontakt**kontakt**kontakt**kontakt****************
		btfss	en_contactFAILtreat
		goto	NO_contactFAILtreatment_@FL.FX
;................................
		movlw	LOW(EPROMadres_for_contactFAIL)
		call	eedatread_one	; kiolvassuk az aktuális sebesség/irány-adat tárolási címét W-be,...
		addlw	01				; ...majd eggyel növelve--> W most az FL/FX-adat tárolási címére mutat,...
	banksel EECON1
		movwf  	EEADRL			; ...amit ide beírunk(kezdetben ez az érték: #D5==CV214).
	banksel	INDF
		movfw	FL.FX_cmd		; az éppen most vett FL/FX-adatot pedig...	
CVwr.LF	call	eedatwrite		; ...megõrizzük itt annak tárolási EEPROM-cellájában(sín-kontaktus-hiba esetére)!!!!
;................................
NO_contactFAILtreatment_@FL.FX;..
		nop
;ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß**kontakt**kontakt**kontakt**kontakt****************
;
;=====================================================
ENTERfromCONTACTerr_TREAT_FL.FXs;====>> beugrás a kontaktus-hiba lekezelésére, illetve egyébkéntis MINDÍG!!!!!!!!
;==>jön: változott-PARANCS-bitek átkódolása(CV33...CV38 által) változott-HARDVER-bitekre......
		movlw	06
		movwf	cntr1			; számláló a 6 vizsgálandó kimenethez (F4...F1+Lrr/Llft+Lfw/Lrht)	
		clrf	akku1			; most a VÁLTOZOTT/NEM-VÁLTOZOTT-BITminta gyûjtõhelye lesz.	
		movlw	LOW(Fx_output_loc)	; CV33...CV46 között vannak a lámpákat+funciókat kapcsoló dekóder-kimenetek kódoló HARDVER-bitmintái!
	banksel EECON1
		movwf	EEADRL
	banksel	INDF
;................................
loop_for_changedBITs;............
		call	eedatread_many	; elõször Lfw-ben lévõ HARDVER-BITmaszk beolvasva, majd sorban: Lrr--F1-F2-F3-F4
		lsrf	changed_FL.FX,f	; változott/nemváltozott-PARANCS-bitek sorban kitolva a CARRY-be. Elõször az Lfw-bitje.
		btfsc	CARY			; átugrás, ha ennek az FL/FX-parancs-bitnek NEM változott az állapota!
		iorwf	akku1,f			; igy gyûlik össze a MEGVÁLTOZOTT HARDVER-bitek bitmintája az AKKU_1-ben(a nem-változottak eleve==0-k)!!
		decfsz	cntr1,f
		goto	loop_for_changedBITs
;................................
		movfw	akku1			; végül az összegyûlt MEGVÁLTOZOTT HARDVER-bitmintát...
		movwf	changed_FL.FX	; átrakjuk ide az alábbi felhasználáshoz:
;=====================================================
;.........innen: ki/be-kapcsolás.................
		movlw	06
		movwf	cntr1			; számláló a 6 kapcsolandó kimenethez (F4...F1+Lrr/Llft+Lfw/Lrht)	
		clrf	akku1			; most pedig a BEkap/KIkap-BITminta gyûjtõhelye lesz.	
		movlw	LOW(Fx_output_loc)	; CV33...CV46 között vannak a lámpákat+funciókat kapcsoló dekóder-kimenetek kódoló HARDVER-bitmintái,...
								; ...sorrendjük: Lfw/Lrht-Lrr/Llft-F1-F2-F3-F4-F5-...-F11-F12
		call	eedatread_one	; W-ben az Lfw/Lrht bitmintája.
		goto	$+2
;................................
pattern	call	eedatread_many	; W-ben a további bitminták. EEADR mindig egyet lépik.
		lsrf	cmd1,f		; ahol BIT=1 ott bekap kell, ahol BIT=0 ott kikap kell (akár lámpa, akár Fx) és akár be/ki volt már akár nem !
		btfsc	CARY		; mivel már úgyis 0 volt ott: igy gyûlik össze a KIkapcsolandó(ahol a vett parancs bitje=0) bitmintája az AKKU_1-ben!!
		iorwf	akku1,f		; BIT=1 esetén pedig: igy gyûlik össze a BEkapcsolandó(ahol a vett parancs bitje==1) bitmintája az AKKU_1-ben!!
		decfsz	cntr1,f
		goto	pattern
;............................
;................................
FLrht.fwd_byBIT.0:;..............
		btfss	changed_FL.FX,0	; vajjon jött-e változás-igény a JOBB/ELÕRE FÕlámpa számára?	Átugrás, ha jött ilyen igény.
		goto	FLlft.bwd_byBIT.1; a JOBB/ELÕRE FÕlámpa számára NINCS VÁLTOZÁS az éppen most vett parancsban: akkor nem piszkáljuk ezt a lámpát!! 
;::::::::::::::::::::::::::::::::		
		btfss	akku1,0			; átugrás, ha JOBB/ELÕRE FÕlámpa BEkap kell.--->MOST: by [*]
		call	MainLampOFFbyDCC; ÁMDE: kikap kell-->RA0 ebben a rutinban kikapcsolva!
		btfsc	akku1,0			; átugrás, ha JOBB/ELÕRE FÕlámpa KIkap kell.
		call	MainLampONbyDCC	; ÁMDE: bekap kell-->RA0 ebben a rutinban bekapcsolva!
;................................
FLlft.bwd_byBIT.1:;..............
		btfss	changed_FL.FX,1	; vajjon jött-e változás-igény a BAL/HÁTRA FÕlámpa számára?		Átugrás, ha jött ilyen igény.
		goto	F1.###_byBIT.2	; a BAL/HÁTRA FÕlámpa számára NINCS VÁLTOZÁS az éppen most vett parancsban: akkor nem piszkáljuk ezt a lámpát!!
;::::::::::::::::::::::::::::::::
		btfss	akku1,1			; átugrás, ha BAL/HÁTRA FÕlámpa BEkap kell.--->MOST: by [*]
		call	MainLampOFFbyDCC; ÁMDE: kikap kell-->RA1 ebben a rutinban kikapcsolva!
		btfsc	akku1,1			; átugrás, ha BAL/HÁTRA FÕlámpa KIkap kell.
		call	MainLampONbyDCC	; ÁMDE: bekap kell-->RA1 ebben a rutinban bekapcsolva!
F1.###_byBIT.2:;.................
		btfss	changed_FL.FX,2	; vajjon jött-e változás-igény az [F1]-által kapcsolt funkció számára?	Átugrás, ha jött ilyen igény.
		goto	F2.###_byBIT.3	; az [F1] számára NINCS VÁLTOZÁS: akkor ez marad úgy ahogy volt!
;::::::::::::::::::::::::::::::::
		btfss	akku1,2			; átugrás, ha ###.1-BEkap kell.--->MOST: by [F1]
		nop						; ÁMDE: kikap kell-->RX.1 kikapcsolva!
		btfsc	akku1,2			; átugrás, ha ###.1-KIkap kell.
		nop				 		; ÁMDE: bekap kell-->RX.1 bekapcsolva!	====>> ITT az F1 nem csinál semmit sem!!!!!!!!
;................................
F2.###_byBIT.3:;.................
		btfss	changed_FL.FX,3	; vajjon jött-e változás-igény az [F2]-által kapcsolt funkció számára?	Átugrás, ha jött ilyen igény.
		goto	F3.###_byBIT.4	; az [F2] számára NINCS VÁLTOZÁS: akkor ez marad úgy ahogy volt!
;::::::::::::::::::::::::::::::::
		btfss	akku1,3			; átugrás, ha ###.2-BEkap kell.--->MOST: by [F2]
		nop						; ÁMDE: kikap kell-->RX.2 kikapcsolva lesz!
		btfsc	akku1,3			; átugrás, ha ###.2-KIkap kell.
		nop						; ÁMDE: bekap kell-->RX.2 bekapcsolva lesz!	====>> ITT az F2 nem csinál semmit sem!!!!!!!!
;................................
F3.###_byBIT.4:;.................
		btfss	changed_FL.FX,4	; vajjon jött-e változás-igény az [F3]-által kapcsolt funkció számára?	Átugrás, ha jött ilyen igény.
		goto	F4.###_byBIT.5	; az [F3] számára NINCS VÁLTOZÁS: akkor ez marad ahogy volt!
;::::::::::::::::::::::::::::::::
		btfss	akku1,4			; átugrás, ha ###.3-BEkap kell.--->MOST: by [F3]
		nop						; ÁMDE: kikap kell-->RX.3 kikapcsolva lesz!
		btfsc	akku1,4			; átugrás, ha ###.3-KIkap kell.
		nop						; ÁMDE: bekap kell-->RX.3 bekapcsolva lesz!	====>> ITT az F3 nem csinál semmit sem!!!!!!!!						
;................................
F4.###_byBIT.5:;.................
		btfss	changed_FL.FX,5	; vajjon jött-e változás-igény az [F4]-által kapcsolt funkció számára?	Átugrás, ha jött ilyen igény.
		goto	end_of_FUNC_ONE	; az [F4] számára NINCS VÁLTOZÁS: akkor ez marad úgy ahogy volt!
;::::::::::::::::::::::::::::::::
		btfss	akku1,5			; átugrás, ha ###.4-BEkap kell.--->MOST: by [F4]
		nop						; ÁMDE: kikap kell-->RX.4 kikapcsolva lesz!
		btfsc	akku1,5			; átugrás, ha ###.4-KIkap kell.
		nop						; ÁMDE: bekap kell-->RX.4 bekapcsolva lesz!	====>> ITT az F4 nem csinál semmit sem!!!!!!!!
;................................
;================================
end_of_FUNC_ONE;=================
		nop
		return		; VIGYÁSZÁ!=> a CMD1 ($61) tartalma mostanra már teljesen el van hülyülve!!
;					;===> visszamegy a fõprogramba a "CALL packet_exec" meghivás alá !!!!!
;
;===================================================================================================================================
;___________________________________________________________________________________________________________________________________
;ÐÐÐÐÐÐÐ-- itt jön a LÁGY BE/KI-kapcsolás szubrutinja a FÕLÁMPÁKHOZ(RA0/RA1==SOFT-PWM-es) --ÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐ
;```````````````````````````````````````````````````````````````````````````````````````````````````````````````````````````````````
; FONTOS: hogy az elsõ vagy a hátsó FÕLÁMPA kapcsolódjon be/ki, azt nem kell vizsgálni, mert ITT hardveresen állítódik a lámpa-irány byRA5!!!!
; TOVÁBBÁ: a DCC-parancs általi be/ki-kapcsoláskor a JOBB/BAL-oldali lámpákat együtt kell kezelni!!!! Külön csak az EFFEKTEK-ben lesz kezelve!! 
MainLampONbyDCC;.....................
		bsf		MAIN_ON.OFFbyDCC	; ezzel jelezzük a BEkapcsoltságát.
MainLampONfromRESTORE;............... -->CV-nyugtázás(blinky) után itt kapcsoljuk vissza a FÕlámpákat!!
		bcf		SlowFadeOFF_active	; biztonságból ezt töröljük.
		bsf		SlowFadeON_active	; igy jelezzük, hogy lágy-BEkapcsolási effektusra van szükség--> az EFFEKT-rutinban meg is fog történni!!
		clrf	SlowFade_cntr		; a számlálót pedig alapra állitjuk.
		return
;::::::::::::::::::::::::::::::::::::
MainLampOFFbyDCC;....................
		bcf		MAIN_ON.OFFbyDCC	; ezzel jelezzük a KIkapcsoltságát.
		bcf		SlowFadeON_active	; biztonságból ezt töröljük.
		bsf		SlowFadeOFF_active	; igy jelezzük, hogy lágy-KIkapcsolási effektusra van szükség--> az EFFEKT-rutinban meg is fog történni!!
		clrf	SlowFade_cntr		; a számlálót pedig alapra állitjuk.
		return
;			
;-------------------------------------------------------------------------------------------
;--LAMP+FUNCTION-ONE --ez a LÁMPA és FUNCTION-ONE group végrehajtás vége --LAMP+FUNCTION-ONE
;÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷
;
;
;
;
;==============================================================================================
;-------FUNCTION-TWO FUNCTION-TWO FUNCTION-TWO FUNCTION-TWO FUNCTION-TWO FUNCTION-TWO----------
;----------------------ez itt a FUNCTION-TWO group végrehajtása a 0. lapon--------------------
;______________________________________________________________________________________________
exec_function_two_group;--------- Function Group Two Instruction: jelenleg az SEMMI + SHUTTLE + MozdVez-Üzem + 4db.EFFEKT-et kapcsolja!!
	banksel	INDF
		decf	cmd_qty,w		; ha 3db-os a paket, akkor itt most 0-érték lesz!
		btfss	ZERO
		goto	unidentified	; HIBA: több mint 3 bájt hosszú!
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
		btfsc	cmd1,4
		goto	exec_F5_F8		; CMD1 formája ekkor: 101-1--F8-F7-F6-F5.
		goto	exec_F9_F12		; CMD1 formája ekkor: 101-0--F12-F11-F10-F9.
;================================
;========================================
exec_F5_F8;..............................		
		btfss	cmd_forConsist_addr		; vajjon Consist-cimre jött ez a parancs? Átugrás, ha IGEN!
		goto	F5_F8_@Decoder_addrd	; különben: Decoder-cimzés esetén--> simán tovább! Igy Decoder-cimzésnél minden változatlan!
;................................
		movlw	LOW(consADRfunc_8_1); a Consist-cimre engedélyezett FUNKCIÓK bitmintája(CV21) van itten: ha bit=1--> enabled.
		call	eedatread_one
		andlw	b'11110000'		; kimeszeljük az Fc4...Fc1 biteket.
		swapf	WREG,w			; W-ben most: 0-0-0-0--Fc8-Fc7-Fc6-Fc5  van.
		andwf	cmd1,f			; CMD1-ben most: ami CV21-ben engedélyezett--> CMD1-ben megmarad. Ami CV21-ben =0--> CMD1-ben törlõdik!!
;								; És a felsõ 4 bit is most: ==0 lesz a CMD1-ben.
		xorlw	b'00001111'		; W= 0-0-0-0--NEGÁLT(Fc8-Fc7-Fc6-Fc5)
		andwf	F5_F12_cmd,w	; W-ben most: ami CV21-ben engedélyezett--> itt törlõdik. Ami CV21-ben =0--> itt megmarad(mint OLD-bit)!!
;								; És ugyanakkor W felsõ négy bitje még mindig ==0.
		iorwf	cmd1,f	; végül CMD1-ben: ami CV21-ben engedélyezett(=1)====>CMD1-ben az ÚJ-Consist parancs szerinti lesz, akár=0/akár=1(F8...F5)!!
; Ami pedig CV21-ben nem engedélyezett(=0)====>CMD1-ben a régi(most aktuális) "F5_F12_cmd" szerint változatlanul megmarad, akár=0/akár=1(F8...F5)!!
;								; És a felsõ 4 bit továbbra is: ==0 lesz a CMD1-ben.
F5_F8_@Decoder_addrd;............
		movfw	cmd1
		xorwf	F5_F12_cmd,w	; összehasonlitás a jelenleg-érvényes F5_F12_cmd-paranccsal,...
		andlw	b'00001111'		; ...ámde csak az alsó, F8...F5 részével!
		btfss	ZERO			; VOLT EGYÁLTALÁN VÁLTOZÁS? Átugrás, ha NEM volt.
		goto	func_twoF5.8_grp_changed
;................................
		bsf		fails			; HIBA-jelzés a FÕ-PROGRAM számára!
		return				; NINCS VÁLTOZÁS az F8...F5 biteken----> akkor itt semmi dolgunk!!
;--------------------------------
func_twoF5.8_grp_changed
		movlw	b'11110000'
		andwf	F5_F12_cmd,f	; F5_F12_cmd-ben most: régi(jelenlegi) F12...F9 bitek változatlanok, F8...F5 bitek nullázódnak.
		movfw	cmd1
		andlw	b'00001111'		; W-ben: felsõ 4 bit==0, alsó 4 biten az ÚJ(vagy változatlan régi) F8...F5 bitek vannak.
		movwf	cmd1			; és igy CMD1-ben is: felsõ 4 bit==0, alsó 4 biten az ÚJ(vagy változatlan régi) F8...F5 bitek vannak.
		iorwf	F5_F12_cmd,f	; F5_F12_cmd-ben most végül: változatlan F12...F9 + ÚJ(vagy változatlan régi) F8...F5 bitek vannak.
;								; itt õrizzük a régi(jelenlegi) F12...F9 biteket; és az ÚJ(vagy változatlan régi) F8...F5 biteket is!!!!		 	
;................................
;ideérkezve tehát "cmd1"-ben ez van---> '0000---F8-F7-F6-F5'
		movlw	04
		movwf	cntr1		; számláló a 4 kapcsolandó kimenethez (F5...F8)	
		clrf	akku1		; bekap/kikap-bitminta gyûjtõhelye az "ABC??-SOUND-HORN/WHISTLE-ENG" számára.	
		movlw	LOW(Fx_output_loc)+06	; CV33...CV46 között vannak a lámpákat+funciókat kapcsoló dekóder-kimenetek kódoló bitmintái,...
								; ...sorrendjük: Lfw-Lrr-F1-F2-F3-F4---F5-F6-F7-F8---F9-F10-F11-F12. --> igy "06" most az F5-re mutat!!
		call	eedatread_one	; W-ben az F5 bitmintája.
		goto	$+2
;................................
patern5_8;.......................
		call	eedatread_many	; W-ben a további bitminták. EEADR mindig egyet lépik.
		lsrf	cmd1,f		; ahol BIT=1 ott bekap kell, ahol BIT=0 ott kikap kell és akár be/ki volt már akár nem !
		btfsc	CARY		; már 0 volt ott: igy gyûlik össze az "ABC??-SOUND-HORN/WHISTLE-ENG" KIkapcsolandó(bit=0) bitmintája az AKKU_1-ben!!
		iorwf	akku1,f		; BIT=1 esetén pedig: igy gyûlik össze az "ABC??-SOUND-HORN/WHISTLE-ENG" BEkapcsolandó bitmintája az AKKU_1-ben!!
		decfsz	cntr1,f
		goto	patern5_8
;................................
		movfw	akku1
		andlw	b'00001111'		; F5(CV39)...F8(CV42) funkció-elhelyezõ-bitek az alsó négy biten vannak ezekben a CV-kben.
		movwf	XXX.SHT.Edir.E_BITs	; az összegyûlt bitmintát áttesszük a végsõ helyére!		
;------------------------------------
;----------------------------------------
;F555555555555555555555555555555555555555
		btfss	XXX.SHT.Edir.E_BITs,0	; [F5] bekapva? Átugrás, ha igen.	--->ABC-MÓD-by-F5 on/off!!	
		nop								; fenti helyett, mert ebben a LOCOban nincs az ABC-nek sem hardverje sem szoftverje!!!!
		btfsc	XXX.SHT.Edir.E_BITs,0	; F5 kikapva? Átugrás, ha igen.
		nop								; fenti helyett, mert ebben a LOCOban nincs az ABC-nek sem hardverje sem szoftverje!!!!																		
;----------------------------------------
;F666666666666666666666666666666666666666
		btfss	XXX.SHT.Edir.E_BITs,1	; [F6] bekapva? Átugrás, ha igen.	---> SHUTTLE-on/off!!		
		goto		SHUTTLE_off			; ÁMDE: F6 kikapva---> SHUTTLE-MÓD-ot kikapcsolni (akár ki volt már akár be).		
SHUTTLE_on;.............................; ekkor pedig: SHUTTLE-MÓD-ot bekapcsolni (akár be volt már akár ki).
		bsf		SHUTTLE_on.off_byF6		; jelzés: SHUTTLE-MÓD BEkapcsolva.
		goto	continueSHUTLE			; az állóhelyzet-ellenõrzés majd az "if_need_SHUTTLE?" alap-beállító rutin elején fog megtörténni!!!!
SHUTTLE_off;.............................
		bcf		SHUTTLE_on.off_byF6		; jelzés: SHUTTLE-MÓD KIkapcsolva.
		bcf		SHUTTLE_in_progres?		; kikapcsoláskor ezt törölni muszáj, mivel csak így adhatunk majd új sebesség-parancsot a LOCO-nak!!!!
		bcf		SETforSHUTTLE_DONE?		; kikapcsoláskor töröljük, hogy újabb BEkap esetén majd újabb számítás/beállítás indulhasson!! 
		goto	continueSHUTLE	
continueSHUTLE;..........................
		nop					
;----------------------------------------
;F777777777777777777777777777777777777777
		btfss	ENGmode_on.off_byF8		; egyáltalán: be van kapcsolva a mozdonyvezetõ-üzemmód az F8 által? Átugrás, ha már be van kapcsolva.
		goto	cont_with_F8			; ÁMDE: még nincs bekapcsolva--> akkor irányt sem állíthatunk az [F7]-tel. De [F8]-cal most bekapható! 	
;........................................
		movf	step_cntr.256,f				; vajjon nulla már a 256-ra normalizált sebesség-lépés(vagyis áll a LOCO)?
		btfss	ZERO						; Átugrás, ha már nulla sebességre lassult a LOCO, és TARTÓSAN OTT IS MARADT.
		goto	not_still_stop_@EngMode_F7	;---> különben NEM válthatunk irányt !!!!
;............................................
	banksel	motorPWMbank
		movf	motorPWMduty,f				; NULLA a motor-PWM értéke ??
		btfss	ZERO						; átugrás, ha NULLA a PWM(MSB)-KITÖLTÉS !!!!	A két LSB-bit úgyis örökké==00.
		goto	not_still_stop_@EngMode_F7	;---> különben NEM válthatunk irányt !!!!
		goto	loco_already_in_stop_@EngMode_F7; ---> CSAK akkor kapcsoljuk be/ki az ENGINEERING-MÓDot, ha NULLA a PWM-KITÖLTÉS!!!!
not_still_stop_@EngMode_F7;......................	
	banksel	INDF
		return		; különben NEM válthatunk irányt !!!!	És ekkor NEM kapcsolhatjuk be/ki az ENGINEERING-MÓDot sem az [F8]-cal!!!!
;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
loco_already_in_stop_@EngMode_F7;;;;;
	banksel	INDF
		btfsc	XXX.SHT.Edir.E_BITs,2	; [F7] kikapva(==0)? Átugrás, ha igen.	---> ELÕRE-irány igénye Engineering-módban!		
		goto	needBWDdir_inEngMode	; ÁMDE: [F7] bekapva(==1)---> HÁTRA-irány igénye Engineering-módban!
;........................................	
needFWDdir_inEngMode;................
	banksel	locoDIRbank
		btfsc	LOCOdirPIN			; a tényleges HARDVERes irány-bit: átugrás, ha most éppen HÁTRA-irányban van a LOCO--> irányt kell váltani.
		goto	cont_with_F8		; CSAKHOGY: most éppen már ugyancsak ELÕRE-irányban van a LOCO--> akkor itt semmit sem kell tenni!
;....................................
	banksel	INDF
		clrf	new_speed.256_@dirchg	; ezt mindenképpen nullázni, hogy magától el ne induljon újra az irányváltás után.
		call	need_forward_direction_fromENG	;==> végül beugrás a tényleges ELÕRE-IRÁNYVÁLTÓ-RUTINba!!!!!!!!
		goto	cont_with_F8
;........................................
needBWDdir_inEngMode;................
	banksel	locoDIRbank
		btfss	LOCOdirPIN			; a tényleges HARDVERes irány-bit: átugrás, ha most éppen ELÕRE-irányban van a LOCO--> irányt kell váltani.
		goto	cont_with_F8		; CSAKHOGY: most éppen már ugyancsak HÁTRA-irányban van a LOCO--> akkor itt semmit sem kell tenni!
;....................................
	banksel	INDF
		clrf	new_speed.256_@dirchg	; ezt mindenképpen nullázni, hogy magától el ne induljon újra az irányváltás után.
		call	need_backward_direction_fromENG	;==> végül beugrás a tényleges HÁTRA-IRÁNYVÁLTÓ-RUTINba!!!!!!!!
		goto	cont_with_F8
;----------------------------------------
;8888888888888888888888888888888888888888
cont_with_F8
	banksel	INDF
		movf	step_cntr.256,f				; vajjon nulla már a 256-ra normalizált sebesség-lépés(vagyis áll a LOCO)?
		btfss	ZERO						; Átugrás, ha már nulla sebességre lassult a LOCO, és TARTÓSAN OTT IS MARADT.
		goto	not_still_stop_@EngMode_F8	;---> különben NEM kapcsolhatjuk be/ki az ENGINEERING-MÓDot !!!!
;............................................
	banksel	motorPWMbank
		movf	motorPWMduty,f				; NULLA a motor-PWM értéke ??
		btfss	ZERO						; átugrás, ha NULLA a PWM(MSB)-KITÖLTÉS !!!!	A két LSB-bit úgyis örökké==00.
		goto	not_still_stop_@EngMode_F8	;---> különben NEM kapcsolhatjuk be/ki az ENGINEERING-MÓDot !!!!	
		goto	loco_already_in_stop_@EngMode_F8; ---> CSAK akkor kapcsoljuk be/ki az ENGINEERING-MÓDot, ha NULLA a PWM-KITÖLTÉS!!!!
not_still_stop_@EngMode_F8;......................	
	banksel	INDF
		return		; különben NEM kapcsolhatjuk be/ki az ENGINEERING-MÓDot !!!!
;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
loco_already_in_stop_@EngMode_F8;;;;;
	banksel	INDF
		btfss	XXX.SHT.Edir.E_BITs,3	; [F8] bekapva? Átugrás, ha igen.	--->ENGINEERING CONTROL-on/off !!
		bcf		ENGmode_on.off_byF8		; ÁMDE [F8] kikapva: ENGINEERING CONTROL-->kikap.
		btfsc	XXX.SHT.Edir.E_BITs,3	; [F8] kikapva? Átugrás, ha igen.		
		bsf		ENGmode_on.off_byF8		; ekkor pedig: ENGINEERING CONTROL-->bekap!
		return
;
;========================================
;========================================	
exec_F9_F12;.............................		
		btfss	cmd_forConsist_addr		; vajjon Consist-cimre jött ez a parancs? Átugrás, ha IGEN!
		goto	F9_F12_@Decoder_addrd	; különben: Decoder-cimzés esetén--> simán tovább! Igy Decoder-cimzésnél minden változatlan!
;................................
		movlw	LOW(consADRfunc_12_9.rL_fL); a Consist-cimre engedélyezett FUNKCIÓK bitmintája van itten: ha bit=1--> enabled.
		call	eedatread_one
		andlw	b'00111100'		; kimeszeljük az Lrrc-Lfwc biteket.
		lsrf	WREG,w
		lsrf	WREG,w			; W-ben most: 0-0-0-0-Fc12-Fc11-Fc10-Fc9  van.
		andwf	cmd1,f			; CMD1-ben most: ami CV22-ben engedélyezett--> CMD1-ben megmarad. Ami CV22-ben =0--> CMD1-ben törlõdik!!
;								; És a felsõ 4 bit is most: ==0 lesz a CMD1-ben.
		xorlw	b'00001111'		; W= 0-0-0-0--NEGÁLT(Fc12-Fc11-Fc10-Fc9)
		swapf	WREG,w			; W= NEGÁLT(Fc12-Fc11-Fc10-Fc9)--0-0-0-0
		andwf	F5_F12_cmd,w	; W-ben most: ami CV22-ben engedélyezett--> itt törlõdik. Ami CV22-ben =0--> itt megmarad(mint OLD-bit)!!
		swapf	WREG,w			; W= 0-0-0-0--engedélyezettek=0/nem-engedélyezettek=OLD_F12...F9
;								; És ugyanakkor W felsõ négy bitje még mindig ==0.
		iorwf	cmd1,f	; végül CMD1-ben: ami CV22-ben engedélyezett(=1)====>CMD1-ben az ÚJ-Consist parancs szerinti lesz, akár=0/akár=1(F12...F9)!!
; Ami pedig CV22-ben nem engedélyezett(=0)====>CMD1-ben a régi(most aktuális) "F5_F12_cmd" szerint változatlanul megmarad, akár=0/akár=1(F12...F9)!!
;								; És a felsõ 4 bit továbbra is: ==0 lesz a CMD1-ben.
F9_F12_@Decoder_addrd;...........
		movfw	cmd1
		swapf	WREG,w			; W= F/f12-F/f11-F/f10-F/f9--0-0-0-0
		xorwf	F5_F12_cmd,w	; összehasonlitás a jelenleg-érvényes F5_F12_cmd-paranccsal,...
		andlw	b'11110000'		; ...ámde csak a felsõ, F12...F9 részével!
		btfss	ZERO			; VOLT EGYÁLTALÁN VÁLTOZÁS? Átugrás, ha NEM volt.
		goto	func_twoF9.12_grp_changed
;................................
		bsf		fails			; HIBA-jelzés a FÕ-PROGRAM számára!
		return		;===> visszamegy a fõprogramba a "CALL packet_exec" meghivás alá !!!!!				
								; mivelhogy NINCS VÁLTOZÁS az F12...F9 biteken----> akkor itt semmi dolgunk!!
;--------------------------------
func_twoF9.12_grp_changed
		movlw	b'00001111'
		andwf	F5_F12_cmd,f	; F5_F12_cmd-ben most: régi(jelenlegi) F8...F5 bitek(alsó) változatlanok, F12...F9 bitek(felsõ) nullázódnak.
		movfw	cmd1
		andlw	b'00001111'		; W-ben: felsõ 4 bit==0, alsó 4 biten az ÚJ(vagy változatlan régi) F12...F9 bitek vannak.
		movwf	cmd1			; és igy CMD1-ben is: felsõ 4 bit==0, alsó 4 biten az ÚJ(vagy változatlan régi) F12...F9 bitek vannak.
		swapf	WREG,w			; W= felsõ 4 biten az ÚJ(vagy változatlan régi) F12...F9 bitek vannak, alsók:--0-0-0-0
		iorwf	F5_F12_cmd,f	; F5_F12_cmd-ben most végül: ÚJ(vagy változatlan régi) F12...F9 bitek + változatlan F8...F5 bitek vannak. 
;								; itt õrizzük az ÚJ(vagy változatlan régi) F12...F9 biteket; és a régi(jelenlegi) F8...F5 biteket is!!!!	 
;................................
;ideérkezve tehát "cmd1"-ben ez van---> '0000---F12-F11-F10-F9'
		movlw	04
		movwf	cntr1		; számláló a 4 kapcsolandó kimenethez (F12...F9)	
		clrf	akku1		; bekap/kikap-bitminta gyûjtõhelye az "effect_BITs" számára.	
		movlw	LOW(Fx_output_loc)+0A	; CV33...CV46 között vannak a lámpákat+funciókat kapcsoló dekóder-kimenetek kódoló bitmintái,...
								; ...sorrendjük: Lfw-Lrr-F1-F2-F3-F4---F5-F6-F7-F8---F9-F10-F11-F12. --> igy "0A" most az F9-re mutat!!
		call	eedatread_one	; W-ben az F9 bitmintája.
		goto	$+2
;................................
patern9_12;......................
		call	eedatread_many	; W-ben a további bitminták. EEADR mindig egyet lépik.
		lsrf	cmd1,f			; ahol BIT=1 ott bekap kell, ahol BIT=0 ott kikap kell és akár be/ki volt már akár nem !
		btfsc	CARY			; már 0 volt ott: igy gyûlik össze az "effect_BITs" KIkapcsolandó(ahol a parancs-bit=0) bitmintája az AKKU_1-ben!!
		iorwf	akku1,f			; BIT=1 esetén pedig: igy gyûlik össze az "effect_BITs" BEkapcsolandó bitmintája az AKKU_1-ben!!
		decfsz	cntr1,f
		goto	patern9_12
;....................................
		clrf	effect_cntr			; alapról induljon.
		clrf	speed_dep_cntr		; és ez is alapról induljon.
		movlw	LOW(shift_forGYRA)	; CV112-rõl behozni.
		call	eedatread_one		; W-ben az aktuális eltolás értéke...		
		clrf	GYRA_pointerRHT		; ezt a pointert nullázni.
		movwf	GYRA_pointerLFT		; ...ezt a pointert pedig az eltolás mértékével elõretolni.
		bcf		GYRA_pointer_dirRHT	; alapból növekedésre a flaget.
		bcf		GYRA_pointer_dirLFT	; alapból növekedésre ezt a flaget is.
	banksel	DCC_bank
;		clrf	RHTlumin_ACTUAL		; ezeket mégse töröljük!
;		clrf	LFTlumin_ACTUAL
		clrf	lumin_cntr			; ezt viszont mindenképpen nullázni.
	banksel	INDF	
		movfw	akku1				; az elõbb összegyûlt biteket elõvesszük, és...
		andlw	b'11110000'			; ...F9(CV43)...F12(CV46) funkció-elhelyezõ-bitek a felsõ négy biten vannak ezekben a CV-kben.
		movwf	effect_BITs			; az összegyûlt bitmintát áttesszük a végsõ helyére!
;
;ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß**kontakt**kontakt**kontakt**kontakt****************
		btfss	en_contactFAILtreat
		goto	NO_contactFAILtreatment_@effects
;....................................
		movlw	LOW(EPROMadres_for_contactFAIL)
		call	eedatread_one		; kiolvassuk az aktuális sebesség/irány-adat tárolási címét W-be,...
		addlw	02					; ...majd kettõvel növelve--> W most az "effect_BITs"-adat tárolási címére mutat,...
	banksel EECON1
		movwf  	EEADRL				; ...amit ide beírunk(kezdetben ez az érték: #D6==CV215).
	banksel	INDF
		movfw	effect_BITs			; az éppen most vett effect-BITs-adatot pedig...	
CVwr.ef	call	eedatwrite			; ...megõrizzük itt annak tárolási EEPROM-cellájában(sín-kontaktus-hiba esetére)!!!!
;....................................
NO_contactFAILtreatment_@effects;....
		nop
;ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß**kontakt**kontakt**kontakt**kontakt****************
;
		movf	effect_BITs,f		
		btfss	ZERO				; vajjon egyáltalán be van kapcsolva valamelyik effekt?	Átugrás, ha egyik sincs bekapcsolva. 
		return		;===> visszamegy a fõprogramba a "CALL packet_exec" meghivás alá BEKAPCSOLT-EFFEKT(EK) esetén!!!!!
;
;--------------------------------
no_effects_ON_atALL;-------------
	pagesel	page_11			; az alábbi rutin az 1. program-memória lapon van.
		call	restore_MainLamps	; elõször kikapcsoljuk, majd visszaállitjuk az eredeti FÕlámpa-beállitásokat(ha BE, akkor SLOW-FADE-módon)!!
	pagesel	page_00			; visszatérünk erre az induló-lapra.	
		return		;===> visszamegy a fõprogramba a "CALL packet_exec" meghivás alá !!!!!			
;
;-------------------------------------------------------------------------------------------
;-----------------------ez a FUNCTION-TWO group 0.-lapi végrehajtás vége -------------------
;÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷
;
;
;
;
;~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
;CONFIG-VARI CONFIG-VARI CONFIG-VARI CONFIG-VARI CONFIG-VARI CONFIG-VARI CONFIG-VARI CONFIG-VARI 
;-CONFIG-VARI ---- a CONFIG-VARIABLEkat akarom itten elérni irásra és olvasásra ---- CONFIG-VARI 
;______________________________________-- a 0. lapon --___________________________________________
exec_config_variable
	banksel	INDF
		btfsc	cmd_forConsist_addr	; a valódi Decoder-cimre(CV-1) jött a parancs? Átugrás, ha tényleg EZEN LOCO Decoder-cimére jött a parancs. 
		return		; a parancs ENNEK a LOCO-nak a CONSIST-cimére jött----> CV-parancsot ITT nem szabad végrehajtani!!!!!!!!...
;....................................
	pagesel	page_11	; a FÕ CONFIG-VARIABLE-k az 1. program-memória lapon vannak($0800...).
		call	exec_config_variable_on11page
	pagesel	page_00	; visszatérünk erre az induló-lapra.
	banksel	INDF
		return		;===> visszamegy a fõprogramba a "CALL packet_exec" meghivás alá !!!!!
;
;=================================================================================================
;_________________________________________________________________________________________________
;
;
;
;
;========================================================================================
;%%%%%%%%%%%%%%%%%%%%%%-- késleltetõk a 0.lapon --%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
;----------------------------------------------------------------------------------------
;RRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRR
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
msec_600
		movlw	d'60'		; 60*10=kb.600 msec---> kb pontosan 600msec.	
		goto	enter_to_delay
msec_100
		movlw	d'10'		; 10*10=100 msec---> eléggé pontosan 100msec.
;
enter_to_delay;.............. delay by W
	banksel	delay_cntr_bank		; 2.bank
		movwf	delay_cntr1		; W*10 msec: külsõ ciklusszámláló	
		;movfw 	INTCON		
		;movwf 	intcon_temp		; ez a COMMON bankban van!
		;bcf   	INTCON,GIE		; ez mégsem kellett eddig!!!!!!!! ÁMDEHA: késõbb problémák lennének, akkor ez segiteni fog!!!!
		;btfsc 	INTCON,GIE		;mert a BCF alatt is jöhet megszakitás, és annak vége 1-re teszi a GIE-t!
		;goto  	$-2
outcycle;::::::::::::::::::::::::::::	
		movlw	d'002'		; a kb.-helyes érték IRQ-üzem esetén 16MHz-nél!!!!
		movwf	delay_cntr_basic	; legbelsõ-ALAP-számláló (ez van a TMR0 helyett!).
		movlw	d'025'		; a kb.-helyes érték IRQ-üzem esetén 16MHz-nél!!!!
		movwf	delay_cntr2			; belsõ ciklusszámláló: igy egy belsõ ciklus= 10 msec-ig tart!		
incycle;.........................
		decfsz	delay_cntr_basic,f	; ALAP lejárt?
		goto 	$-1				; még nem.
		decfsz	delay_cntr2,f		; belsõ lejárt?
		goto	incycle			; még nem.
;................................
		decfsz	delay_cntr1,f		; külsõ ciklusszámláló lejárt?		
		goto	outcycle		; még nem.
;::::::::::::::::::::::::::::::::::::
	;banksel	INDF	
		;clrf	TMR0				; timer-0 nullázása
		;bcf	t0ovr				; túlcsordulás-jelzés törlése
		;movfw 	intcon_temp			; COMMON bankban van!
		;movwf 	INTCON			; és akkor ezek sem kellenek!!----> megszakitás -- SZÜKSÉG SZERINT -- újra engedélyezve!
	banksel	INDF
		return
;
;%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
;-CONFIG-VARI ---- a CONFIG-VARIABLEk 0.lapi rutinjának ez a vége ---- CONFIG-VARI CONFIG-VARI 
;÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷
;	
;
;
;				
;==================================================================
;  ===================== DATA-EEPROM dolgok======================		
;==================================================================	
eedatread_one
	banksel EECON1
		movwf 	EEADRL
		clrf	EEADRH
eedatread_many
	banksel EECON1
		bcf		EECON1,CFGS		; hogy ne a Config/userID területet válassza.
		bcf		EECON1,EEPGD	; a DATA-EEPROMot olvassuk.
		bsf   	EECON1,RD
		incf  	EEADRL,f
		clrf	EEDATH		; elõbb ezt nullázzuk,...
		movfw 	EEDATL		; ...utána olvassuk ki ezt, hogy a ZÉRÓ/NEM-ZÉRÓ flag helyesen álljon be!!
	banksel INDF
		return
;÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷
eedatwrite		; elõzõleg az EEADRL-ba már beirtuk az irandó cimet! W-ben az irandó adat van!
	banksel EECON1			; 3.bank
		movwf 	EEDATL
		clrf	EEDATH
		clrf	EEADRH
;????????????????????????
	banksel	STKPTR		; 31.bank--> következik az összes "eedatwrite"-meghívás visszatérési címének ellenõrzése==>> vajjon érvényes a meghívás?
;::::::::::::::::::::::::
maybe_CVwr.sp
		movfw	TOSH
		xorlw	HIGH(CVwr.sp + 1)	; "spd.dir_cmd"-bájt õrzése kontakt-hiba esetére(SPEED-DIR állapota)!! Az F5...F8 állapotot nem õrizzük!
		btfss	ZERO
		goto	maybe_CVwr.LF
;........................
		movfw	TOSL
		xorlw	LOW(CVwr.sp + 1)
		btfss	ZERO
		goto	maybe_CVwr.LF
		goto	CVwr_calling_found
;::::::::::::::::::::::::
maybe_CVwr.LF
		movfw	TOSH
		xorlw	HIGH(CVwr.LF + 1)	; "FL.FX_cmd"-bájt õrzése kontakt-hiba esetére(FL+F1...F4 állapota)!! Az F5...F8 állapotot nem õrizzük!
		btfss	ZERO
		goto	maybe_CVwr.ef
;........................
		movfw	TOSL
		xorlw	LOW(CVwr.LF + 1)
		btfss	ZERO
		goto	maybe_CVwr.ef
		goto	CVwr_calling_found
;::::::::::::::::::::::::
maybe_CVwr.ef
		movfw	TOSH
		xorlw	HIGH(CVwr.ef + 1)	; "effect_BITs"-bájt õrzése kontakt-hiba esetére(F9...F12 állapota)!! Az F5...F8 állapotot nem õrizzük!
		btfss	ZERO
		goto	maybe_CVwr.6
;........................
		movfw	TOSL
		xorlw	LOW(CVwr.ef + 1)
		btfss	ZERO
		goto	maybe_CVwr.6
		goto	CVwr_calling_found
;::::::::::::::::::::::::
maybe_CVwr.6
		movfw	TOSH
		xorlw	HIGH(CVwr.6 + 2)	; az elsõ write-byte.	Azért +2, mert MAKRO-hívással megy az 1. lapról!!
		btfss	ZERO
		goto	maybe_CVwr.8
;........................
		movfw	TOSL
		xorlw	LOW(CVwr.6 + 2)
		btfss	ZERO
		goto	maybe_CVwr.8
		goto	CVwr_calling_found
;::::::::::::::::::::::::	
maybe_CVwr.8
		movfw	TOSH
		xorlw	HIGH(CVwr.8 + 2)	; az elsõ write-bit.
		btfss	ZERO
		goto	maybe_CVwr.7
;........................
		movfw	TOSL
		xorlw	LOW(CVwr.8 + 2)
		btfss	ZERO
		goto	maybe_CVwr.7
		goto	CVwr_calling_found
;::::::::::::::::::::::::	
maybe_CVwr.7
		movfw	TOSH
		xorlw	HIGH(CVwr.7 + 2)	; a második write-byte.
		btfss	ZERO
		goto	maybe_CVwr.9
;........................
		movfw	TOSL
		xorlw	LOW(CVwr.7 + 2)
		btfss	ZERO
		goto	maybe_CVwr.9
		goto	CVwr_calling_found
;::::::::::::::::::::::::	
maybe_CVwr.9
		movfw	TOSH
		xorlw	HIGH(CVwr.9 + 2)	; a második write-bit.
		btfss	ZERO
		goto	maybe_CVwr.0
;........................
		movfw	TOSL
		xorlw	LOW(CVwr.9 + 2)
		btfss	ZERO
		goto	maybe_CVwr.0
		goto	CVwr_calling_found
;::::::::::::::::::::::::	
maybe_CVwr.0
		movfw	TOSH
		xorlw	HIGH(CVwr.0 + 1)	; reset: consist-bájt törlése.
		btfss	ZERO
		goto	maybe_CVwr.1
;........................
		movfw	TOSL
		xorlw	LOW(CVwr.0 + 1)
		btfss	ZERO
		goto	maybe_CVwr.1
		goto	CVwr_calling_found
;::::::::::::::::::::::::	
maybe_CVwr.1
		movfw	TOSH
		xorlw	HIGH(CVwr.1 + 1)	; reset: a gyári CV29 beírása.
		btfss	ZERO
		goto	maybe_CVwr.2
;........................
		movfw	TOSL
		xorlw	LOW(CVwr.1 + 1)
		btfss	ZERO
		goto	maybe_CVwr.2
		goto	CVwr_calling_found
;::::::::::::::::::::::::	
maybe_CVwr.2
		movfw	TOSH
		xorlw	HIGH(CVwr.2 + 1)	; reset: error-byte törlése.
		btfss	ZERO
		goto	maybe_CVwr.3
;........................
		movfw	TOSL
		xorlw	LOW(CVwr.2 + 1)
		btfss	ZERO
		goto	maybe_CVwr.3
		goto	CVwr_calling_found
;::::::::::::::::::::::::	
maybe_CVwr.3
		movfw	TOSH
		xorlw	HIGH(CVwr.3 + 1)	; reset: index-HI törlése.
		btfss	ZERO
		goto	maybe_CVwr.4
;........................
		movfw	TOSL
		xorlw	LOW(CVwr.3 + 1)
		btfss	ZERO
		goto	maybe_CVwr.4
		goto	CVwr_calling_found
;::::::::::::::::::::::::	
maybe_CVwr.4
		movfw	TOSH
		xorlw	HIGH(CVwr.4 + 1)	; reset: index-LO törlése.
		btfss	ZERO
		goto	maybe_CVwr.5
;........................
		movfw	TOSL
		xorlw	LOW(CVwr.4 + 1)
		btfss	ZERO
		goto	maybe_CVwr.5
		goto	CVwr_calling_found
;::::::::::::::::::::::::	
maybe_CVwr.5
		movfw	TOSH
		xorlw	HIGH(CVwr.5 + 1)	; CONSIST: consist-cím/irány beírása.
		btfss	ZERO
		goto	invalid_CVwr_calling
;........................
		movfw	TOSL
		xorlw	LOW(CVwr.5 + 1)
		btfss	ZERO
		goto	invalid_CVwr_calling
		goto	CVwr_calling_found
;::::::::::::::::::::::::	
invalid_CVwr_calling;::::
		RESET		; ==> nem találta a hívó címét: nem érvényes helyrõl történt EEPROM-írás hívása, vagy GOTO volt, vagy EGYÉB!!!!!!!!
;____________________________
;============================
CVwr_calling_found;==========
;????????????????????????????
	banksel	EECON1
		movfw 	INTCON			; minden bankban elérhetõ!!
		movwf 	intcon_temp		; ez a COMMON bankban van.
		bcf   	INTCON,GIE	
		btfsc 	INTCON,GIE	;mert a BCF alatt is jöhet megszakitás, és annak vége 1-re teszi a GIE-t!
		goto  	$-2
;
		bcf		EECON1,CFGS		; hogy ne a Config/userID területet válassza.
		bcf		EECON1,EEPGD	; a DATA-EEPROMot irjuk.		
		bsf   	EECON1,WREN
;	
		movlw 	0055
		movwf 	EECON2
		movlw 	00AA
		movwf 	EECON2
		bsf   	EECON1,WR		; start írás.
		bcf   	EECON1,WREN		; ez már nincs hatással a megkezdett írásra!
		btfsc 	EECON1,WR		; átugrás, ha komplett már az irás.
		goto  	$-2
;		
		incf  	EEADRL,f		; CV-címet léptetjük.
	banksel	DCC_bank		;-->alábbiak az IRQ fenti kikapcsolása miatt ajánlatosak!!!!
		clrf	packet_status	; új vétel elölrõl indul...
		bcf		packet_ready	; ...és lehet új vétel...
		bcf		equal_rx		; ...nomeg nem-azonos lesz.
		clrf	main_cntr.4msec	; ezt sem árt nullázni.
	banksel	INDF	
		clrf	TMR0			; timer-0 nullázása
		bcf		t0ovr			; túlcsordulás-jelzés törlése
		movfw 	intcon_temp		; ez a COMMON bankban van.
		movwf 	INTCON			; IRQ-t újra engedélyezzük(vagy nem).	[minden bankban elérhetõ!!]
		bcf   	PIR2,EEIF
		return
;
;EEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEE
;
;
;
;









	ORG	0x07FE
		nop
		RESET
;
;RRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRR------------------------------------------------
;00000000000000000000000000000 --- itt van vége a  0. lapnak --- 0000000000000000000000000000000000000--------EGYELÕRE!!!!!!!!
;RRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRR------------------------------------------------
;
;
;
;
;
;
;1111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111--------------------------------
;1111111111111111 --- az 1. program-memória lap rutinjai jönnek itten --- 111111111111111111111111111111111--------------------------------
;1111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111--------------------------------
;
	ORG 0x0800	; az 1. program-memória lap 
page_11	; ------- GOTO/CALL-hivatkozás erre a lap-névre történhet!
;_____________________________________________________________________
;
;
;********************************************************************************
;***SHUTTLE-MÓD****MÁGNES-NÉLKÜLI SHUTTLE-MÓD-kezelése on 1.lap****SHUTTLE-MÓD***
;********************************************************************************
;
;================================================================================
acc.dec_spd.load_ctrl_@SHUTTLE; ideérkezéskor az INDF-bankban vagyunk!!
;================================================
	banksel	INDF					; ide rendszeresen ~66...85 usec-onként jut el!!!!
		movfw	status_forSHUTTLE	; a SHUTTLE-FOLYAMAT aktuális állapotát W-be töltjük.
		brw
		goto	WAITING_atSTATION		
		goto	SPEEDING.UP_atSTART
		goto	KEEPING_PERMANENT_SPEED
		goto	SLOWING.DOWN_atEND
;====================================
;
;====================================
;WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW
WAITING_atSTATION;=================>>ide ~ 40...66 usec-onként jut el, amennyiben ebben a STATUS-ban van a folyamat!!!!
	banksel	INDF
		movlw	main_cntr.4msec_limit	; számláló limitértéke ==dec91---> 91 * 44usec = 4,004 msec.
	banksel	DCC_bank				
		subwf	main_cntr.4msec,w	; W= f-w= (main_cntr.4msec - dec91). 
		btfss	CARY				; és vajjon elérte ezt a 4msec-határt? Átugrás, ha elérte/átlépte.
		goto	cont_wTIMER.1_@WAIT	; nem érte el--> folytatjuk a lekérdezéssel: lejárt a TIMER-1 20msec-os idõzítése?
;....................................
		clrf	main_cntr.4msec		; lejárat után újra a kezdõértékre==nullára. Ide 3,99...4,06msec idõnként jut el!!
	banksel	INDF
;....................................
;
	MAKRO_101	operation_on_effects; Ide most is 3,99ms...4,06msec idõnként jut el!!	Ez "banksel INDF"-fel indul és INDF-ben tér vissza!!
;
cont_wTIMER.1_@WAIT;---------------->>ide ~ 40...66 usec-onként jut el!!!!
	banksel	INDF
		btfss	PIR1,TMR1IF		; átugrás, ha lejárt a TIMER-1 20msec-os idõzítése.
		return	; ÁMDE: még nem járt le--> visszatérés a 0.lapon lévõ "ACCEL/DECEL"-rutinba, az "acc.dec_spd.load_ctrl_@SHUTTLE" meghívása alá!!!!
;===============================; Ide pontosan 20msec-onként jut el(mérve: 19,9930...20,0140 usec)!!!!
		incf	timerLO_forSHT,f; és ekkor ezt 20msec-onként léptetjük a SHUTTLE-üzemmód ÁLLOMÁSI-VÁRAKOZÁS idejének számlálójaként!
		btfsc	ZERO			; átugrás, ha az LSB-cntr még nem fordult át.
		incf	timerHI_forSHT,f; átfordult a 20msec-os LSB-számláló--> MSB is lépik.		
		nop
		bcf		T1CON,TMR1ON	; TIMER-1-et leállítjuk.
		movlw	HIGH(.65536 - .40000 + .60)	; 40.000--> a 20msec-os TIMER-1 alap-idõzítéséhez(TIMER.1 prescale = 1:2).
		movwf	TMR1H
		movlw	LOW(.65536 - .40000 + .60)	; kivonása a {65536==2 exp 16}-ból--> mert a TIMER-1 felfelé számol. 60--> tapasztalati helyesbítés. 
		movwf	TMR1L
		bsf		T1CON,TMR1ON	; TIMER-1-et újra-meg-újra indítjuk ezzel az idõvel!
		bcf		PIR1,TMR1IF		; az IR-flaget pedig töröljük.
;::::::::::::::::::::::::::::::::
cont_withTIMER.vs.waitingTIME;::; Ide pontosan 20msec-onként jut el(mérve: 19,9930...20,0140 usec)!!!!
		movlw	LOW(waitingTIME_atSTATIONs)	
	MAKRO_101	eedatread_one	; a [sec]-ban megadott várakozási idõt beolvassuk W-be,...
		movwf	multLSB			; ...és betöltjük ide mint szorzandót.
		movlw	.50				; ez lesz a szorzó--> mivel a TIMER.1 20msec-onként léptette a "timerHI/LO_forSHT" számlálót.
	MAKRO_101	multiply_8x8	; eredmény a [multMSB : multLSB]-ben keletkezik.
		movfw	multMSB
		subwf	timerHI_forSHT,w; W= f-w= TIMER.Hi - WAIT.MSB		
		btfss	CARY			; átugrás, ha: TIMER.Hi >= WAIT.MSB (de mikor eléri, akkor EGYENLÕ!).
		return	; ÁMDE: még nem érte el--> visszatérés a 0.lapon lévõ "ACCEL/DECEL"-rutinba, az "acc.dec_spd.load_ctrl_@SHUTTLE" meghívása alá!!!!
;::::::::::::::::::::::::::::::::::::
		movfw	multLSB
		subwf	timerLO_forSHT,w; W= f-w= TIMER.Lo - WAIT.LSB
		btfss	CARY			; átugrás, ha: TIMER.Lo >= WAIT.LSB
		return					; ÁMDE: TIMER.Hi már elérte a határt, de a TIMER.Lo még alatta van--> ezért visszatérünk...
;:::::::::::::::::::::::::::::::; ...a 0.lapon lévõ "ACCEL/DECEL"-rutinba, az "acc.dec_spd.load_ctrl_@SHUTTLE" meghívása alá!!!!
;================================
WAITtimeOVER_@SHT;::::::::::::::;===> elérte/átlépte--> akkor IRÁNYVÁLTÁS, és a következõ lépés a FELGYORSULÁS lesz!!
		movlw	HIGH(speed.256_tabla)	; ==#0F--> mivel a táblázat most a $0FD0 címen van a program-memóriában.
		movwf	FSR1H				
		movfw	new_speed_@SH	; értéke csak: 06/12/18 lehet.
		addlw	LOW(speed.256_tabla)
		movwf	FSR1L			; ezáltal FSR1H/L a [$0FD0 + (06/12/18)] címre mutat.
		moviw	0[INDF1]		; kiolvassuk az adott sebességlépéshez(06/12/18) tartozó 256-ra normalizált értéket(#26/#55/#8D).
		movwf	new_speed.256	; amit ide letárolunk---> ezt az értéket kell elérnie a "step_cntr.256"-nak a most következõ FELGYORSULÁS során!!
		movwf	new_speed.256_@dirchg	; és még ide is--> erre szüksége van az alábbi IRÁNYVÁLTÓ-rutinnak az irányváltás utáni felgyorsuláshoz!!
		clrf	step_cntr.256	; ezt biztonságból nullázzuk, bár már úgyis ==00 volt a lelassulás végén.
		nop
		movfw	acce.deceTIMER_@SH	; a gyorsitási-alapértéket pedig most betöltjük...
		movwf	acce.dece_cntr_@SH	; ...a gyorsitási idõzitõ-számlálóba a következõ FELGYORSULÁSI-RÉSZFOLYAMAT számára.
		clrf	timerHI_forSHT	; ezt a FÕ-számlálót is nullázzuk az innentõl induló FELGYORSÍTÁS IDÕ-mérésére--> a késõbbi levonáshoz!!!!
		clrf	timerLO_forSHT
;................................
		bcf		T1CON,TMR1ON	; elõször is: TIMER-1-et leállítjuk, akár állt akár ment.
		movlw	HIGH(.65536 - .40000 + .60)	; 40.000--> a 20msec-os TIMER-1 alap-idõzítéséhez(TIMER.1 prescale = 1:2).
		movwf	TMR1H
		movlw	LOW(.65536 - .40000 + .60)	; kivonása a {65536==2 exp 16}-ból--> mert a TIMER-1 felfelé számol. 60--> tapasztalati helyesbítés. 
		movwf	TMR1L
	banksel	motorPWMbank
		clrf	motorPWMduty	; biztonságból nullázzuk a PWM(MSB)-kitöltést.
	banksel	locoDIRbank
		btfsc	LOCOdirPIN		; ==PORTA,RA5: a tényleges HARDVERes IRÁNY-bit jelenleg. Átugrás, ha HÁTRA-irány volt eddig.		
		goto	change_toBWD_@SHT
;¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤
change_toFWD_@SHT;.......................
	banksel	INDF							
	MAKRO_101	need_forward_direction_fromSH	; eltart pontosan ~3,5 másodpercig!		
		bsf		actual_dir		; a rend kedvéért jelezzük is a váltást.
		bsf		T1CON,TMR1ON	; TIMER-1-et MOST megindítjuk ezzel az idõvel a FELGYORSULÁSI FOLYAMAT idejének számlálásához!
		bcf		PIR1,TMR1IF		; az IR-flaget pedig töröljük.	
		movlw	01
		movwf	status_forSHUTTLE	; a STATUS-t pedig ==01-re állítjuk--> a "new_speed.256"-ra TÖRTÉNÕ FELGYORSULÁS következik!!!!
	banksel	DCC_bank
		clrf	main_cntr.4msec		; ezt pedig a gyorsulás pontos idõzítéséhez muszáj nullázni!
	banksel	INDF
		return		;===>> VÉGÜL visszatérés a 0.lapon lévõ "ACCEL/DECEL"-rutinba, az "acc.dec_spd.load_ctrl_@SHUTTLE" meghívása alá!!!!!!!!
;¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤  
change_toBWD_@SHT;.......................
	banksel	INDF							
	MAKRO_101	need_backward_direction_fromSH	; eltart pontosan ~3,5 másodpercig!		
		bcf		actual_dir		; a rend kedvéért jelezzük is a váltást.
		bsf		T1CON,TMR1ON	; TIMER-1-et MOST megindítjuk ezzel az idõvel a FELGYORSULÁSI FOLYAMAT idejének számlálásához!
		bcf		PIR1,TMR1IF		; az IR-flaget pedig töröljük.
		movlw	01
		movwf	status_forSHUTTLE	; a STATUS-t pedig ==01-re állítjuk--> a "new_speed.256"-ra TÖRTÉNÕ FELGYORSULÁS következik!!!!	
	banksel	DCC_bank
		clrf	main_cntr.4msec		; ezt pedig a gyorsulás pontos idõzítéséhez muszáj nullázni!
	banksel	INDF	
		return		;===>> VÉGÜL visszatérés a 0.lapon lévõ "ACCEL/DECEL"-rutinba, az "acc.dec_spd.load_ctrl_@SHUTTLE" meghívása alá!!!!!!!!
;
;====================================
;UUUUUUUUUUUUUUUUUUUUUUUUUUUUUUUUUUUU
SPEEDING.UP_atSTART;=================>>ide ~ 66...85 usec-onként jut el, amennyiben ebben a STATUS-ban van a folyamat!!!!
	banksel	INDF
		btfss	PIR1,TMR1IF		; átugrás, ha lejárt a TIMER-1 20msec-os idõzítése.
		goto	cont_w4ms@SPD.UP; ÁMDE: még nem járt le.
;::::::::::::::::::::::::::::::::
		incf	timerLO_forSHT,f; és ekkor ezt 20msec-onként léptetjük a SHUTTLE-üzemmód felgyorsulási idejének számlálójaként!
		btfsc	ZERO			; átugrás, ha az LSB-cntr még nem fordult át.
		incf	timerHI_forSHT,f; átfordult a 20msec-os LSB-számláló--> MSB is lépik.		
		nop
		bcf		T1CON,TMR1ON	; TIMER-1-et leállítjuk.
		movlw	HIGH(.65536 - .40000 + .60)	; 40.000--> a 20msec-os TIMER-1 alap-idõzítéséhez(TIMER.1 prescale = 1:2).
		movwf	TMR1H
		movlw	LOW(.65536 - .40000 + .60)	; kivonása a {65536==2 exp 16}-ból--> mert a TIMER-1 felfelé számol. 60--> tapasztalati helyesbítés. 
		movwf	TMR1L
		bsf		T1CON,TMR1ON	; TIMER-1-et újra-meg-újra indítjuk ezzel az idõvel!
		bcf		PIR1,TMR1IF		; az IR-flaget pedig töröljük.
;::::::::::::::::::::::::::::::::
cont_w4ms@SPD.UP;::::::::::::::::
		movlw	main_cntr.4msec_limit	; számláló limitértéke ==dec91---> 91 * 44usec = 4,004 msec.
	banksel	DCC_bank				
		subwf	main_cntr.4msec,w	; W= f-w= (main_cntr.4msec - dec91). 
		btfss	CARY				; és vajjon elérte ezt a 4msec-határt? Átugrás, ha elérte/átlépte.
		goto	just_spd.ld_ctrl_@SH.ACCE	; nem érte el: igy csak egy "speed.load_control"-t végzünk, változatlan "target_mV" értékkel!!
;............................................
		clrf	main_cntr.4msec		; lejárat után újra a kezdõértékre==nullára. Ide 3,99...4,06msec idõnként jut el!!
	banksel	INDF
;....................................
;
	MAKRO_101	operation_on_effects; Ide most is 3,99ms...4,06msec idõnként jut el!!	Ez "banksel INDF"-fel indul és INDF-ben tér vissza!!
;	
;....................................
cont_withACCELERATION;--------------; ~4msec-onként jut el ide!
		decfsz	acce.dece_cntr_@SH,f; ez számol lefelé az "acce.deceTIMER_@SH" kezdõértékrõl! Átugrás, ha már nullára futott.
		goto	just_spd.ld_ctrl_@SH.ACCE	; még nem nulla--> így csak egy "speed.load_control"-t végzünk, változatlan "target_mV" értékkel!!
;--------------------------------------------
		movfw	step_cntr.256		; ebben van a PILLANATNYI "speed/step.256" érték a lassitási/gyorsitási szakaszban.
		subwf	new_speed.256,w		; W= f-w= (new_speed.256) - (step_cntr.256)---> CÉL_speed.256 - PILLANATNYI_speed.256
		btfsc	ZERO				; átugrás, ha még nem érte el a kivánt sebességet.
		goto	new_spd.256_ISreached_@SH.ACCE	; HURRÁ: már az elõzõ "acc.dec_spd.load_ctrl_@SHUTTLE" lefutásakor elérte a kivánt sebességet!!
;************************************************
still_NEED_acceleration;*************
		incf	step_cntr.256,f		; eggyel növeljük a 256-ra normalizált sebesség-lépést!  Ide ("acce.deceTIMER_@SH" * 4msec)-idõnként jut el.
		movfw	acce.deceTIMER_@SH	; a gyorsitási-alapértéket újra betöltjük...
		movwf	acce.dece_cntr_@SH	; ...az éppen most 0-ra futott gyorsitási idõzitõ-számlálóba.
;
	MAKRO_101	calculate_target_mV	; ÚJABB mV-értékeket kalkulál a "step_cntr.256" transzformált lépésértékhez a "target_mV" regiszterbe,...
;									; ...amivel aztán alább majd egy "speed.load_control_byPDFF"-et végzünk!!
		goto	just_spd.ld_ctrl_@SH.ACCE	; --> most is egy tényleges "speed.load_control"-t végzünk, de már az ÚJ "target_mV" értékkel!!
;********************************************
new_spd.256_ISreached_@SH.ACCE;******
		movfw	TMR1H
		sublw	HIGH(((.65536 - .40000 + .60) + .65536) / .2)	; W= lit-w= (tmr.1_HI-tartomány közepe) - TMR1.H
		btfsc	CARY				; átugrás, ha a "TMR1.H" már a tartomány[(65536-40000+60)-tól 65536-ig] felsõ felében van ekkor.
		goto	noNEEDrounding		; ÁMDE: még a tartomány alsó felében van--> nincs szükség kerekítésre.
;....................................	
		incf	timerLO_forSHT,f	; "TMR1.H" a tartomány felsõ felében van--> eggyel felfelé kerekítjük!
		btfsc	ZERO
		incf	timerHI_forSHT,f
;ÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐ
;=====>> itt kell levonni a most elért "timerHI/LO_forSHT" idõ kétszeresét a "limitHI/LO_forSHT.EPRM"-ból, és az eredmény lesz...
;		...a "limitHI/LO_forSHT.act"-idõ, vagyis az új TOTÁL-IDÕ a SHUTTLE-folyamat megállás/megfordulás elõtti LELASSULÁSÁNAK kezdetéig!!!!!!!!
;		...vagy másképpen fogalmazva: az éppen most következõ ÁLLANDÓ-SEBESSÉGÛ-HALADÁS egyszeri TOTÁL-IDEJE lesz ez.
noNEEDrounding
		lslf	timerLO_forSHT,w	; W= 2 * timerLO_forSHT		
		rlf		timerHI_forSHT,f	; most: [timerHI_forSHT : W] = (2 * mért-ACCELE-idõ) == (2 * feltételezett-DECELE-idõ) !!
		subwf	limitLO_forSHT.EPRM,w	; W= f-w= limitLO_forSHT.EPRM - (2 * timerLO_forSHT)
		movwf	limitLO_forSHT.act	; a fenti kivonás eredménye lesz az aktuális idõ-LO a most következõ ÁLLANDÓ-SEBESSÉGÛ-HALADÁS számára!
		movfw	timerHI_forSHT
		subwfb	limitHI_forSHT.EPRM,w	; W= f-w= limitHI_forSHT.EPRM - (2 * timerHI_forSHT) - negCY(==borrow)	!!
		movwf	limitHI_forSHT.act	; a fenti kivonás eredménye lesz az aktuális idõ-HI a most következõ ÁLLANDÓ-SEBESSÉGÛ-HALADÁS számára!		
;		; tehát végülis: limitHI/LO_forSHT.act = limitHI/LO_forSHT.EPRM - [2 * timerHI/LO_forSHT(a felgyorsulás végénél)] !!!!
;==> a fentiekben kiszámított "limitHI/LO_forSHT.act" értéke azonban csak az ELÕRE-irányú ÁLLANDÓ-SEBESSÉGÛ-HALADÁS esetén OK!!!!
;==> HÁTRA-irányú haladás esetén még további kiigazítás szükséges az alábbiakban:
	banksel	locoDIRbank
		btfsc	LOCOdirPIN			; ==PORTA,RA5: a tényleges HARDVERes IRÁNY-bit jelenleg. Átugrás, ha most HÁTRA-irányú a haladás.
		goto	presentDIR_isFWD	; most ELÕRE-irány érvényes--> nincs további korrekció!!
;::::::::::::::::::::::::::::::::::::
presentDIR_isBWD;::::::::::::::::::::
	banksel	INDF
		movfw	TIMEcorr_forBWDdir	; az aktuális sebességhez tartozó hátrameneti korrekciós értéket W-be töltjük,...
		subwf	limitLO_forSHT.act,f; ...amivel még tovább csökkentjük az elõbb kiszámított aktuális limit értékét. Így, és...
		clrw						; a kivonandó HI-bájtja mindíg: ==00--> mert a korrekció csak egy-bájtos értékû!
		subwfb	limitHI_forSHT.act,f; ...így. Végül: limitHI/LO_forSHT.act(forBWD) = limitHI/LO_forSHT.act(forFWD) - KORREKCIÓ - CYneg(==borrow).
;::::::::::::::::::::::::::::::::::::		
presentDIR_isFWD;::::::::::::::::::::
	banksel	INDF
;ðððððððððððððððððððððððððððððððððððð
		bcf		T1CON,TMR1ON	; TIMER-1-et leállítjuk.
		movlw	HIGH(.65536 - .40000 + .60)	; 40.000--> a 20msec-os TIMER-1 alap-idõzítéséhez(TIMER.1 prescale = 1:2).
		movwf	TMR1H
		movlw	LOW(.65536 - .40000 + .60)	; kivonása a {65536==2 exp 16}-ból--> mert a TIMER-1 felfelé számol. 60--> tapasztalati helyesbítés. 
		movwf	TMR1L
		bsf		T1CON,TMR1ON	; TIMER-1-et végül megindítjuk ezzel az idõvel az ÁLLANDÓ-SEBESSÉGÛ-HALADÁS idejének mérésére!
		bcf		PIR1,TMR1IF		; az IR-flaget pedig töröljük.
;................................
		clrf	timerHI_forSHT		; ezt a felfelé-számlálót pedig a most induló ÁLLANDÓ-SEBESSÉGÛ részfolyamathoz nullázzuk,...
		clrf	timerLO_forSHT		; ...mivel ez számol felfelé 20msec-onként, amíg el nem éri a fent kiszámított "limitHI/LO_forSHT.act"-t!!
		movlw	02
		movwf	status_forSHUTTLE	; a STATUS-t pedig ==02-re állítjuk--> a "new_speed.256"-tal TÖRTÉNÕ SEBESSÉGTARTÁS következik!!!!	
;ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
just_spd.ld_ctrl_@SH.ACCE;ßßßßßßßßßßß
	banksel	INDF
	MAKRO_101	speed.load_control_byPDFF
		return		;===>> ÁLLANDÓ visszatérés a 0.lapon lévõ "ACCEL/DECEL"-rutinba, az "acc.dec_spd.load_ctrl_@SHUTTLE" meghívása alá!!!!!!!!
;
;====================================
;PPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPPP
KEEPING_PERMANENT_SPEED;=================>>ide ~ 66...85 usec-onként jut el, amennyiben ebben a STATUS-ban van a folyamat!!!!
	banksel	INDF
		movlw	main_cntr.4msec_limit	; számláló limitértéke ==dec91---> 91 * 44usec = 4,004 msec.
	banksel	DCC_bank				
		subwf	main_cntr.4msec,w	; W= f-w= (main_cntr.4msec - dec91). 
		btfss	CARY				; és vajjon elérte ezt a 4msec-határt? Átugrás, ha elérte/átlépte.
		goto	cont_wTIMER.1_@PERM	; nem érte el--> folytatjuk a lekérdezéssel: lejárt a TIMER-1 20msec-os idõzítése?
;									; és a "speed.load_control" is alább történik majd meg, változatlan "target_mV" értékkel!!
;....................................
		clrf	main_cntr.4msec		; lejárat után újra a kezdõértékre==nullára. Ide 3,99...4,06msec idõnként jut el!!
	banksel	INDF
;....................................
;
	MAKRO_101	operation_on_effects; Ide most is 3,99ms...4,06msec idõnként jut el!!	Ez "banksel INDF"-fel indul és INDF-ben tér vissza!!
;
cont_wTIMER.1_@PERM;---------------->>ide ~ 66...85 usec-onként jut el!!!!
	banksel	INDF
		btfss	PIR1,TMR1IF		; átugrás, ha lejárt a TIMER-1 20msec-os idõzítése.
		goto	just_spd.ld_ctrl_@SH.PERM; ÁMDE: még nem járt le--> így csak egy "speed.load_control"-t végzünk, változatlan "target_mV" értékkel!!
;::::::::::::::::::::::::::::::::
		incf	timerLO_forSHT,f; és ekkor ezt 20msec-onként léptetjük a SHUTTLE-üzemmód ÁLLANDÓ-SEBESSÉGÛ-HALADÁS idejének számlálójaként!
		btfsc	ZERO			; átugrás, ha az LSB-cntr még nem fordult át.
		incf	timerHI_forSHT,f; átfordult a 20msec-os LSB-számláló--> MSB is lépik.		
		nop
		bcf		T1CON,TMR1ON	; TIMER-1-et leállítjuk.
		movlw	HIGH(.65536 - .40000 + .60)	; 40.000--> a 20msec-os TIMER-1 alap-idõzítéséhez(TIMER.1 prescale = 1:2).
		movwf	TMR1H
		movlw	LOW(.65536 - .40000 + .60)	; kivonása a {65536==2 exp 16}-ból--> mert a TIMER-1 felfelé számol. 60--> tapasztalati helyesbítés. 
		movwf	TMR1L
		bsf		T1CON,TMR1ON	; TIMER-1-et újra-meg-újra indítjuk ezzel az idõvel!
		bcf		PIR1,TMR1IF		; az IR-flaget pedig töröljük.
;::::::::::::::::::::::::::::::::
cont_withTIMER.vs.LIMIT;::::::::; Ide pontosan 20msec-onként jut el(mérve: 19,9930...20,0140 usec)!!!!
		movfw	limitHI_forSHT.act
		subwf	timerHI_forSHT,w	; W= f-w= TIMER.Hi - LIMIT.Hi
		btfss	CARY				; átugrás, ha: TIMER.Hi >= LIMIT.Hi (de mikor eléri, akkor EGYENLÕ!).											
		goto	just_spd.ld_ctrl_@SH.PERM	; még alatta van a TIMER.HI--> nem kell további vizsgálat,...
;:::::::::::::::::::::::::::::::::::::::::::; ...így csak "speed.load_control"-t végzünk, változatlan "target_mV" értékkel!!
		movfw	limitLO_forSHT.act
		subwf	timerLO_forSHT,w	; W= f-w= TIMER.Lo - LIMIT.Lo
		btfss	CARY				; átugrás, ha: TIMER.Lo >= LIMIT.Lo
		goto	just_spd.ld_ctrl_@SH.PERM	; TIMER.Hi már elérte a határt, de a TIMER.Lo még alatta van,...
;:::::::::::::::::::::::::::::::::::::::::::; ...így csak "speed.load_control"-t végzünk, változatlan "target_mV" értékkel!!
PERMANENT_SPEED_isOVER;:::::::::::::;====>> lejárt az ÁLLANDÓ-SEBESSÉGÛ-HALADÁS ideje!!!!
		clrf	new_speed.256		; nulla sebességet állítunk be--> ez lesz a most következõ LELASSULÁSI részfolyamat végcélja!!
		movfw	acce.deceTIMER_@SH	; a lassítási-alapértéket pedig most betöltjük...
		movwf	acce.dece_cntr_@SH	; ...a lassítási idõzitõ-számlálóba a következõ LELASSULÁSI-RÉSZFOLYAMAT számára.
		bcf		T1CON,TMR1ON		; TIMER-1-et pedig leállítjuk a LELASSULÁSI-RÉSZFOLYAMAT egészére--> ott nem kell számolni/mérni semmit!!
		movlw	03
		movwf	status_forSHUTTLE	; a STATUS-t pedig ==03-ra állítjuk--> a NULLA SEBESSÉGRE TÖRTÉNÕ LELASSULÁS következik!!!!	
;€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€
just_spd.ld_ctrl_@SH.PERM;€€€€€€€€€€€
	banksel	INDF
	MAKRO_101	speed.load_control_byPDFF
		return		;===>> ÁLLANDÓ visszatérés a 0.lapon lévõ "ACCEL/DECEL"-rutinba, az "acc.dec_spd.load_ctrl_@SHUTTLE" meghívása alá!!!!!!!!
;
;====================================
;DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDD
SLOWING.DOWN_atEND;=================>>ide ~ 40...48 usec-onként jut el, amennyiben ebben a STATUS-ban van a folyamat!!!!
	banksel	INDF
		movlw	main_cntr.4msec_limit	; számláló limitértéke ==dec91---> 91 * 44usec = 4,004 msec.
	banksel	DCC_bank				
		subwf	main_cntr.4msec,w	; W= f-w= (main_cntr.4msec - dec91). 
		btfss	CARY				; és vajjon elérte ezt a 4msec-határt? Átugrás, ha elérte/átlépte.
		goto	just_spd.ld_ctrl_@SH.DECE	; nem érte el: igy csak egy "speed.load_control"-t végzünk, változatlan "target_mV" értékkel!!
;............................................
		clrf	main_cntr.4msec		; lejárat után újra a kezdõértékre==nullára. Ide 3,99...4,06msec idõnként jut el!!
	banksel	INDF
;....................................
;
	MAKRO_101	operation_on_effects; Ide most is 3,99ms...4,06msec idõnként jut el!!	Ez "banksel INDF"-fel indul és INDF-ben tér vissza!!
;
;....................................
cont_withDECELERATION;---------------
		decfsz	acce.dece_cntr_@SH,f; ez számol lefelé az "acce.deceTIMER_@SH" kezdõértékrõl! Átugrás, ha már nullára futott.
		goto	just_spd.ld_ctrl_@SH.DECE	; még nem nulla--> csak egy "speed.load_control"-t végzünk, változatlan "target_mV" értékkel!!
;--------------------------------------------
		movf	step_cntr.256,f		; ebben van a PILLANATNYI "speed/step.256" érték a lassitási/gyorsitási szakaszban.
		btfsc	ZERO				; átugrás, ha még nem érte el a kivánt sebességet.
		goto	ZERO_spd.256_ISreached_@SH.DECE	; HURRÁ: már az elõzõ "acc.dec_spd.load_ctrl_@SHUTTLE" lefutásakor elérte a NULLA sebességet!!	
;************************************************
still_NEED_deceleration;*************
		decf	step_cntr.256,f		; eggyel csökkentjük a 256-ra normalizált sebesség-lépést! Ide ("acce.deceTIMER_@SH" * 4msec)-idõnként jut el.
		movfw	acce.deceTIMER_@SH	; a lassitási-alapértéket újra betöltjük...
		movwf	acce.dece_cntr_@SH	; ...az éppen most 0-ra futott lassitási idõzitõ-számlálóba.
;
	MAKRO_101	calculate_target_mV	; ÚJABB mV-értékeket kalkulál a "step_cntr.256" transzformált lépésértékhez a "target_mV" regiszterbe,...
;									; ...amivel aztán alább majd egy "speed.load_control_byPDFF"-et végzünk!!
		goto	just_spd.ld_ctrl_@SH.DECE	; még nem nulla--> egy tényleges "speed.load_control"-t végzünk, az ÚJ "target_mV" értékkel!!
;********************************************
ZERO_spd.256_ISreached_@SH.DECE;*****
		clrf	timerHI_forSHT		; ezt a felfelé-számlálót pedig a most kezdõdõ ÁLLOMÁSI VÁRAKOZÁS részfolyamathoz nullázzuk!
		clrf	timerLO_forSHT
		nop
		bcf		T1CON,TMR1ON	; TIMER-1-et leállítjuk.
		movlw	HIGH(.65536 - .40000 + .60)	; 40.000--> a 20msec-os TIMER-1 alap-idõzítéséhez(TIMER.1 prescale = 1:2).
		movwf	TMR1H
		movlw	LOW(.65536 - .40000 + .60)	; kivonása a {65536==2 exp 16}-ból--> mert a TIMER-1 felfelé számol. 60--> tapasztalati helyesbítés. 
		movwf	TMR1L
		bsf		T1CON,TMR1ON	; TIMER-1-et újra indítjuk ezzel az idõvel az ÁLLOMÁSI-VÁRAKOZÁS idejének méréséhez!
		bcf		PIR1,TMR1IF		; az IR-flaget pedig töröljük.
		nop
		movlw	00
		movwf	status_forSHUTTLE	; a STATUS-t pedig ==00-ra állítjuk--> az ÁLLOMÁSI-VÁRAKOZÁS következik!!!!	
;&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&&
just_spd.ld_ctrl_@SH.DECE;&&&&&&&&&&&
	banksel	INDF
	MAKRO_101	speed.load_control_byPDFF
		return		;===>> ÁLLANDÓ visszatérés a 0.lapon lévõ "ACCEL/DECEL"-rutinba, az "acc.dec_spd.load_ctrl_@SHUTTLE" meghívása alá!!!!!!!!
;
;÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷
;###############################################################################################
;
;
;_______________________________________________________________________________________________
;*************SHUTTLE woMAGNET***********SHUTTLE woMAGNET***********SHUTTLE woMAGNET************
;¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤
if_need_SHUTTLE?;===>Ide rendszeresen ~8,9/~15,9usec-onként jut el!!!! Ezalatt a 25km/órás SOGLIOLA max.0,001mm-t tesz meg!!
	banksel	INDF
		btfss	enab.disab_SHUTTLE	; vajjon a CV49/5.bitjén enabled az INGÁZÓ-ÜZEMMÓD? Átugrás, ha engedélyezett.
		return			; ÁMDE: ez nem engedélyezett!!
;====================================
		btfss	SHUTTLE_on.off_byF6	; egyátalán: az [F6]-tal be van kapcsolva a SHUTTLE-MÓD? Átugrás, ha be van.
		return			; ÁMDE: nincs bekapcsolva!!
;====================================
		movf	step_cntr.256,f		; vizsgálat: teljesen áll a LOCO szoftveresen?
		btfss	ZERO				; átugrás, ha áll.
		return			; ÁMDE: még szoftveresen sem áll a LOCO!!--> csak ÁLLÓ HELYZETBEN indíthatjuk el az INGÁZÓ-ÜZEMMÓDOT!!!!		
;======================================>> mivelhogy pontosan ettõl a helytõl fog számítani a "shuttle_totalLENGTH" távolság!!
	banksel	motorPWMbank
		movf	motorPWMduty,f		; és vajjon NULLA a motor-PWM értéke(hardveres álló-helyzet)?
	banksel	INDF
		btfss	ZERO				; átugrás, ha NULLA a PWM-KITÖLTÉS is.
		return			; ÁMDE: hardveresen még nem áll a LOCO!!--> csak ÁLLÓ HELYZETBEN indíthatjuk el az INGÁZÓ-ÜZEMMÓDOT!!!!	
;====================================
		movfw	new_speed			; ÁLL a LOCO! De vajjon érkezett-e egy "nem-nulla sebességû" sebesség-parancs?
		btfsc	ZERO				; átugrás, ha valódi nem-nulla sebesség-parancsot kapott a LOCO--> mert ez lesz az ÁLLANDÓ sebessége!
		return			; ITT VÁRAKOZUNK egy tényleges NEM-NULLA sebesség-parancs megérkezésére!!!!!!!! 
;------------------------------------
		btfss	actual_dir			; átugrás, ha most még ÁLL A LOCO és a most vett parancsban NEM-NULLA a sebesség, ÉS ELÕRE-IRÁNY érkezett!
		return			; VAGY ITT VÁRAKOZUNK, amíg NEM-NULLA SEBESSÉGÛ + ELÕRE-IRÁNYÚ parancs nem érkezik!!!!!!!! 				
;====================================
		btfsc	SETforSHUTTLE_DONE?	; átugrás csak akkor, ha még nem történtek meg az alábbi alap-számítások/beállítások.
		return			; ÁMDE: a SHUTTLE-MÓD alap-számításait/beállításait már elvégeztük--> nem állítgatunk újra-és-újra!!!!		 
;====================================
;====================================		
calculations_forSHUTTLE;:::::::::::::
	banksel	INDF
		movlw	.06				; elõzetesen feltételezve.
		movwf	new_speed_@SH
		clrf	cntr2			; CNTR.2=00 lesz--> mint idõ-táblabeli mutató.
		movfw	new_speed
		sublw	.08				; W= lit-w= 08 - new_speed
		btfsc	CARY			; átugrás, ha: new_speed > 08
		goto	found_new.speed@SH	; megvan--> new_speed a 01...08 tartományba esik--> new_speed_@SH tehát a 06. sebességlépés lesz(cntr2=00)!
;................................	
		movlw	.18				; elõzetesen feltételezve.
		movwf	new_speed_@SH
		incf	cntr2,f
		incf	cntr2,f			; CNTR.2=02 lesz--> mint idõ-táblabeli mutató.
		movlw	.17
		subwf	new_speed,w		; W= f-w= new_speed - 17
		btfsc	CARY			; átugrás, ha: new_speed < 17
		goto	found_new.speed@SH	; megvan--> new_speed a 17...28 tartományba esik--> new_speed_@SH tehát a 18. sebességlépés lesz(cntr2=02)!
;................................		 
		movlw	.12
		movwf	new_speed_@SH	; megvan--> new_speed a 09...16 tartományba esik--> new_speed_@SH tehát a 12. sebességlépés lesz(cntr2=01)!
		decf	cntr2,f			; CNTR.2=01 lesz--> mint idõ-táblabeli mutató.
;................................
found_new.speed@SH;.............; csak ez a három sebesség lehetséges SHUTTLE módban--> 06./12./18. !!!!!!!!							
		movlw	LOW(ACCE.DECE_timer_@SH)
	MAKRO_101	eedatread_one
		movwf	acce.deceTIMER_@SH
		movlw	LOW(current_SHT.LENGTH)
	MAKRO_101	eedatread_one
		movwf	akku1		; az aktuális SHUTTLE-hossz FELE van az AKKU.1-ben!
		sublw	(.160/2)	; W= lit-w= 80 - length/2
		btfsc	CARY		; átugrás, ha: (length > 160cm).
		goto	cont_wTIMEchart	; (length =< 160cm)--> "acce.deceTIMER_@SH" = 02 marad!
;............................
		incf	acce.deceTIMER_@SH,f
		movfw	akku1
		sublw	(.240/2)	; W= lit-w= 120 - length/2
		btfsc	CARY		; átugrás, ha: (length > 240cm).
		goto	cont_wTIMEchart	; (length > 160cm & length =< 240cm)--> "acce.deceTIMER_@SH" = 03 lett!
;............................
		incf	acce.deceTIMER_@SH,f; (length > 240cm)--> "acce.deceTIMER_@SH" = 04 lett!									
;:::::::::::::::::::::::::::: 
cont_wTIMEchart;:::::::::::::
		movfw	acce.deceTIMER_@SH	; a fentiekben kalkulált gyorsitási-alapértéket pedig betöltjük...
		movwf	acce.dece_cntr_@SH	; ...ebbe a lefelé-számlálóba az induláskori elsõ felgyorsulás számára!
;==> Így a "step_cntr.256" elsõ lépése/az elsõ target_mV-kalkuláció/elsõ NEM-NULLA result_PWM eredmény csak 2*4(3*4/4*4)msec múlva esedékes!!!!
;==> Ezalatt a 20msec alapidejû TIMER-1 még nem járt le, tehát még eggyel sem léptethette a "timerHI/LO_forSHT"-számlálót!!!!
		movlw	LOW(current_SHT.LENGTH)	; az aktuális hossz EEPROM-címét W-be töltjük.
		incf	WREG,w		; eggyel növelve épp az elsõ IDÕ-táblázat elõtti fél-hosszra mutat!
		movwf	akku2		; ezt az EEPROM-címet ide eltesszük.
	MAKRO_101	eedatread_one	; az ott lévõ félhosszt W-be töltve...
		xorwf	akku1,w		; ...összehasonlítjuk az AKTUÁLIS SH-félhosszal.
		btfsc	ZERO		; átugrás, ha nem ez az IDÕ-táblázat kell.
		goto	found_TIMEchart	; ÁMDE MEGVAN: az elsõ hosszhoz tartozó IDÕ-táblát fogjuk használni a továbbiakban!
;............................
		movfw	akku2		; az elõbb eltett címet felvesszük, és...
		addlw	.10			; ...még további 10-et adunk hozzá, mert az IDÕ-táblázatok 10-bájtonként helyezkednek el az EEPROM-ban.
		movwf	akku2		; ide visszamentjük a 10-el növelt mindenkori értéket.
	MAKRO_101	eedatread_one	; az ott lévõ félhosszt W-be töltve...
		xorwf	akku1,w		; ...összehasonlítjuk az AKTUÁLIS SH-félhosszal.
		btfsc	ZERO		; átugrás, ha nem ez az IDÕ-táblázat kell.
		goto	found_TIMEchart	; ÁMDE MEGVAN: a második hosszhoz tartozó IDÕ-táblát fogjuk használni a továbbiakban!
;............................
		movfw	akku2		; az elõbb eltett címet felvesszük, és...
		addlw	.10			; ...még további 10-et adunk hozzá, mert az IDÕ-táblázatok 10-bájtonként helyezkednek el az EEPROM-ban.
		movwf	akku2		; ide visszamentjük a 10-el növelt mindenkori értéket.
	MAKRO_101	eedatread_one	; az ott lévõ félhosszt W-be töltve...
		xorwf	akku1,w		; ...összehasonlítjuk az AKTUÁLIS SH-félhosszal.
		btfsc	ZERO		; átugrás, ha nem ez az IDÕ-táblázat kell.
		goto	found_TIMEchart	; ÁMDE MEGVAN: a harmadik hosszhoz tartozó IDÕ-táblát fogjuk használni a továbbiakban!
;............................
		return			; CSAKHOGY: a háromból egyik idõ-tábla hossza sem egyezik az aktuális SH-hosszal--> így itt elakad a SHUTTLE-folyamat!!!! 
;----------------------------
found_TIMEchart;.............
		incf	akku2,f		; a megtalált táblakezdet-címet még eggyel növeljük--> így AKKU-2 pontosan a megfelelõ IDÕ-táblázat kezdetére mutat!
;==> elõször a kétbájtos LIMIT-eket töltjük fel az EEPROM-ból:
		lslf	cntr2,w		; az elõzõleg már megadott --sebességtõl függõ-- mutatót kettõvel szorozva W-be töltjük,...
		addwf	akku2,w		; ...majd hozzáadva a fentiekben megtalált IDÕ-tábla-kezdetet,...
	MAKRO_101	eedatread_one	; ...végül kiolvassuk a táblából az IDÕ Hi-értékét(közben EEADRL eggyel lépett), amit...
		movwf	limitHI_forSHT.EPRM	; ...betöltünk ide mint mindenkori FIX.HI-from-EEPROM értéket.
	MAKRO_101	eedatread_many	; aztán kiolvassuk a táblából az IDÕ Lo-értékét is, amit...
		movwf	limitLO_forSHT.EPRM	; ...pedig ide töltünk be mint mindenkori FIX.LO-from-EEPROM értéket.
;==> azután a hátrameneti egybájtos korrekció értékét töltjük be az EEPROM-ból:
		movfw	cntr2		; és most újra: az elõzõleg már megadott --sebességtõl függõ-- mutatót W-be töltjük,...
		addwf	akku2,w		; ...majd hozzáadva a fentiekben megtalált IDÕ-tábla-kezdetet,...
		addlw	06			; ...továbbá még 6-ot, hogy a hátrameneti-korrekciókra mutasson(ezek csak egybájtosak),...
	MAKRO_101	eedatread_one	; ...és végül onnan is kiolvassuk a megfelelõ korrekciós értéket, amit...
		movwf	TIMEcorr_forBWDdir	; ...aztán itt õrzünk az idõk majdani --hátrameneti-- korrigáláshoz.					
;:::::::::::::::::::::::::::::::: 
		clrf	timerHI_forSHT	; a SHUTTLE-folyamat minden állapotában mûködõ felfelé-számlálókat nullázzuk,...
		clrf	timerLO_forSHT	; ...most éppen azért, hogy az elsõ FELGYORSULÁS idejét megszámolja --mint levonandót-- az utána következõ...
		nop						; ...ÁLLANDÓ-SEBESSÉGÛ-HALADÁS idejének kiszámításához!!
		movlw	HIGH(speed.256_tabla)	; ==#0F--> mivel a táblázat most a $0FD0 címen van a program-memóriában.
		movwf	FSR1H
		movfw	new_speed_@SH	; értéke csak: 06/12/18 lehet.
		addlw	LOW(speed.256_tabla)
		movwf	FSR1L			; ezáltal FSR1H/L a [$0FD0 + (06/12/18)] címre mutat.
		moviw	0[INDF1]		; kiolvassuk az adott sebességlépéshez(06/12/18) tartozó 256-ra normalizált értéket(#26/#55/#8D),...
		movwf	new_speed.256	; ...amit ide letárolunk---> ezt az értéket kell elérnie a "step_cntr.256"-nak a most következõ felgyorsítás során!!
		clrf	step_cntr.256	; ezt az egyes-lépés-felfelé-számlálót pedig a meginduláshoz(felgyorsuláshoz) nullázzuk.
		bcf		dir_changed		; biztonságból ezt is töröljük,...
		clrf	new_speed.256_@dirchg	; ...meg még ezt is.
		nop
		bcf		T1CON,TMR1ON	; elõször is: TIMER-1-et leállítjuk, akár állt akár ment.
		movlw	HIGH(.65536 - .40000 + .60)	; 40.000--> a 20msec-os TIMER-1 alap-idõzítéséhez.
		movwf	TMR1H
		movlw	LOW(.65536 - .40000 + .60)	; kivonása a {65536==2 exp 16}-ból--> mert a TIMER-1 felfelé számol. 60--> tapasztalati helyesbítés. 
		movwf	TMR1L
		bsf		T1CON,TMR1ON	; végül TIMER-1-et megindítjuk ezzel az idõvel az elsõ FELGYORSULÁSI FOLYAMAT idejének számlálásához!
		bcf		PIR1,TMR1IF		; az IR-flaget pedig töröljük.
;................................
		bsf		SETforSHUTTLE_DONE?	; jelzés: az alapvetõ beállítások már megtörténtek.
		movlw	01
		movwf	status_forSHUTTLE	; a 01=="SPEEDING.UP_atSTART"-folyamattal kezdõdik a SHUTTLE-MÓD!
		bsf		SHUTTLE_in_progres?	; ezzel jelezzük: innentõl kezdve majd INDULNIA és TARTANIA KELL A MÁGNES-NÉLKÜLI SHUTTLE-FOLYAMATNAK!!!!
	banksel	DCC_bank
		clrf	main_cntr.4msec		; ezt pedig a gyorsulás pontos idõzítéséhez muszáj nullázni!
	banksel	INDF
		return
;
;*************SHUTTLE woMAGNET***********SHUTTLE woMAGNET***********SHUTTLE woMAGNET************
;¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤¤
;
;********************************************************************************
;*****mágnes-nélküli SHUTTLE-MÓD vége********mágnes-nélküli SHUTTLE-MÓD vége*****
;********************************************************************************
;
;
;
;
;===================================================================================================
;==== ------>> REGULARLY ACCELERATION/DECELERATION Mozdonyvezetõ Üzemmódban az 1.lapon <<------ ====
;===================================================================================================
acc.dec_spd.load_ctrl_@EnginMode;---->>>>Ekkor leginkább a forgatógombról érkezik a parancs a vezérlõtõl!!!!
;------------------------------------
continue_acc.dec_spd.dir_0_@E.M.
	banksel	INDF			
		movlw	main_cntr.4msec_limit	; számláló limitértéke ==dec91---> 91 * 44usec = 4,004 msec.
	banksel	DCC_bank
		subwf	main_cntr.4msec,w	; W= f-w= (main_cntr.4msec - dec91).
	banksel	INDF
		btfss	CARY				; elérte a határt? Átugrás, ha elérte/átlépte.
		goto	just_speed.load_control_@E.M.; nem érte el: csak egy tényleges "speed.load_control"-t végzünk, változatlan "target_mV" értékkel!!
;:::::::::::::::::::::::::::::::::::::::::::::
	banksel	DCC_bank 
		clrf	main_cntr.4msec		; lejárat után újra a kezdõértékre==nullára. Ide 3,99ms...4,06msec idõnként jut el!!
	banksel	INDF
;....................................
;
	MAKRO_101	operation_on_effects; Ide most is 3,99ms...4,06msec idõnként jut el!!	Ez "banksel INDF"-fel indul és INDF-ben tér vissza!!
;	
;....................................
		decfsz	SVCmode_timer,f		; SZERVIZ-mód idõzitése lejárt?
		goto	continue_acc.dec_spd.dir_1_@E.M.; átugrás: még nem járt le.
		bcf		serviceMODE			; de lejárt: "SZERVIZ-módban vagyunk"-jelzõ törlése!
;....................................
continue_acc.dec_spd.dir_1_@E.M.
		decfsz	acce.dece_timer,f	; ez számol lefelé az "actual_accel.decel_rate" kezdõértékrõl! Átugrás, ha már nullára futott.
		goto	just_speed.load_control_@E.M.; még nem nulla: csak egy tényleges "speed.load_control"-t végzünk, változatlan "target_mV" értékkel!!
;............................................. 
		movfw	step_cntr.256		; ebben van a PILLANATNYI "speed/step.256" érték a lassitási/gyorsitási szakaszban.
		subwf	new_speed.256,w		; W= f-w= (new_speed.256) - (step_cntr.256)---> CÉL_speed.256 - PILLANATNYI_speed.256
		btfss	ZERO				; átugrás, ha már az elõzõ "acc.dec_spd.load_ctrl_@EnginMode" lefutásakor elérte a kivánt sebességet...
		goto	accel.decel_necessary_@E.M.	; továbbugrás: még nem érte el a kivánt sebességet.
;....................................
		incf	acce.dece_timer,f	; ...és ezesetben 1-et állitunk be a számlálóban, hogy a fenti "DECFSZ	acc.dec_timer,f" igy is jól mûködjön!	
		goto	new_speed.256_is_reached_@E.M.	; HURRÁ: elérte a kivánt sebességet---> csak "speed.load_control" lesz!
accel.decel_necessary_@E.M.;.....................
		btfss	CARY				; átugrás, ha a kivánt sebesség még mindig NAGYOBB, mint a jelenlegi--->tovább gyorsitani!
		goto	decel_necessary_@E.M.; elugrás, mert a kivánt sebesség még mindig KISEBB, mint a jelenlegi--->tovább lassitani!
accel_necessary_@E.M.;................
		incf	step_cntr.256,f	; eggyel növeljük a 256-ra normalizált sebesség-lépést!  Ide "actual_accel.decel_rate"-tõl függõ idõnként jut el.
		movfw	Vmin
		subwf	step_cntr.256,w		; W= f-w= step_cntr.256 - Vmin		-->	CARY=0 lesz ha a pillanatnyi sebesség Vmin alatt van.
		btfss	CARY				; átugrás, ha azonos vagy felette van!
		subwf	step_cntr.256,f		; alatta van: STEP_CNTR.256= f-w= step_cntr.256 - w = step_cntr.256 - (step_cntr.256-Vmin) = Vmin lesz!!
 									; ilymódon induláskor azonnal az 1.sebesség-lépésre(==Vmin-ra) ugrik===>> nincs nyögdécselõ döcögés!!!!
		movfw	actual_accel.decel_rate	; az aktuális gyorsitási-alapértéket újra betöltjük...
		movwf	acce.dece_timer			; ...az éppen most 0-ra futott gyorsitás/lassitási idõzitõ-számlálóba.
		goto	continue_acc.dec_spd.dir_2_@E.M.
decel_necessary_@E.M.;...............
		decf	step_cntr.256,f	; eggyel csökkentjük a 256-ra normalizált sebességlépést! Ide "actual_accel.decel_rate"-tõl függõ idõnként jut.
		movfw	Vmin
		subwf	step_cntr.256,w		; W= f-w= step_cntr.256 - Vmin		-->	CARY=0 lesz ha a pillanatnyi sebesség Vmin alatt van.
		btfss	CARY				; átugrás, ha azonos vagy felette van!
		clrf	step_cntr.256		; alatta van: STEP_CNTR.256==0 !!
 									; ilymódon 0-ra lassuláskor azonnal 0(stop) értéket vesz fel===>> nincs nyögdécselõ döcögés!!!!
		movfw	actual_accel.decel_rate	; az aktuális lassitási-alapértéket újra betöltjük...
		movwf	acce.dece_timer		; ...az éppen most 0-ra futott gyorsitás/lassitási idõzitõ-számlálóba.
;....................................
continue_acc.dec_spd.dir_2_@E.M.	
		nop						; ide nem kerül semmi--> az "actual_accel.decel_rate" sohasem lehet nulla!!!!
;................................
;....................................		
	MAKRO_101	calculate_target_mV	; mV-értékeket kalkulál a "step_cntr.256" transzformált lépésértékhez a "target_mV" regiszterbe.
;....................................
new_speed.256_is_reached_@E.M.
		nop			; ide sem kell semmi--> az irányváltás a FUNCTION-TWO-ban történik az [F7] értéke(0-->elõre/1-->hátra)alapján!!!!
;------------------------------------
just_speed.load_control_@E.M.
	MAKRO_101	speed.load_control_byPDFF	; "target_mV" és "ADRESH" -ból "result_PWM"-et kalkulál PDFF-szabályzás alapján!!
		return
;_______________________________________________________________________________________________________________________________________________

ÍGY_MÛKÖDIK_ALÁBBIAK_SZERINT:
;==================================
;Egy tök-új „accel.decel_speed.load_control” rutin lett ITT létesítve a MozVez-üzemmódhoz!!!!
;----az „accel.decel_speed.load_control” kezdetéhez be kellett tenni egy vizsgálatot:
;	 	-->ha MozdonyVezetõ-üzemmódban vagyunk, akkor a "acc.dec_spd.load_ctrl_@EnginCtrl"-rutinra lépünk!! 
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;----MozdonyVezetõ-üzemmód bekapcsolása az [F8] alapján történik a FUNCTION-TWO-ban: csak akkor kapcsolható be,...
;	 	...ha teljesen álló helyzetû a LOCO!!
;----Kikapcsolása is ugyancsak álló helyzetben lehetséges!?!
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;----MozdonyVezetõ-üzemben az "actual_accel.decel_rate" aktuális értéket egy 28-elemû táblázatból kap az éppen vett „new_speed” értéke alapján.
;	 	--Például ha a 28.sebességhez tartozó érték=03(ekkor ~3mp alatt gyorsul fel a 28. sebességre/lassul le 28.-ról nullára),...
;	 	...vagy pl. ha az 1.sebességhez tartozó érték=30(ekkor ~30mp alatt gyorsul fel nulláról a 28.sebességre).
;----ez a „new_speed” a beérkezett parancs szerint kap értéket, mégpedig a VEZÉRLÕ forgatógombjának helyzete alapján,...
;		 ...vagyis ekkor célszerû azt használni a parancs-állomáson!!
;	 ----Ez a „new_speed” azonban itt a MozdonyVezetõ-üzemben nem sebesség-lépést, hanem gyorsulás/lassulás-fokozatot jelent:
;	 	--jobban elforgatott potméter--> erõsebb gyorsulás/lassulás!! 
;----továbbá MozdonyVezetõ-üzemben gyorsításkor (gomb jobbra fordítva: FWDdir/gyorsítás) a „new_speed.256” értékét 255-re kell állítani,...
;	 	...míg lassításkor (gomb balra fordítva: BWDdir/lassítás) a „new_speed.256” értékét 00-ra kell állítani.
;----ha viszont MozdonyVezetõ-üzemben a vett sebesség==nulla, akkor meg kell szüntetni a további gyorsítást/lassítást, és az éppen akkor elért...
;	 	...sebességet kell megtartani: ehhez a „new_speed.256” értékét az éppen aktuális "step_cntr.256"-ból kell venni. 
;	 ----Mindezeket a beállításokat is persze az „exec_speed.dir_fwd/bwd”-bõl  a 'MozdonyVezetõ-üzemmód' alapján elágaztatott új...
;		 ..."exec_speed_fwd.bwd_@EnginMode"-rutinban kell megtenni.
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;----Az irányváltás pedig a FUNCTION-TWO-ban történik az [F7] alapján, ugyancsak ÁLLÓ helyzetbe!!
;_______________________________________________________________________________________________________________________________________________
;
;===================================================================================================
;============= ------>> accel/decel Mozdonyvezetõ Üzemmódban 1.lapon VÉGE <<------ =================
;===================================================================================================
;
;
;===================================================================================================
;============ ------>> SEBESSÉG-feldolgozás Mozdonyvezetõ Üzemmódban az 1.lapon <<------ ===========
;===================================================================================================
exec_speed_fwd.bwd_@EnginMode;---->>>>Ekkor leginkább a forgatógombról érkezik a SEBESSÉG-parancs a vezérlõtõl!!!!
;--------------------------------->>>>Ami itt viszont a gyorsítás/lassítás mértékét jelenti!!	Az IRÁNYVÁLTÁS viszont az [F7] által történik!!
	banksel	INDF				; ideérkezéskor már át van rendezve a CMD1:    1-dir-s0-s4---s3-s2-s1-s0
;------------ az új parancs most már "régivé" válik --------------------
		movfw	cmd1			; az ÚJ (de már átrendezett) parancsot...
		xorwf	spd.dir_cmd,w	; ...összehasonlitom a jelenleg-érvényes "spd.dir_cmd"-paranccsal(ami szintén átrendezett!).
		btfss	ZERO			; VOLT EGYÁLTALÁN VÁLTOZÁS? Átugrás, ha NEM volt.
		goto	speed_dir_changed_@EngMode
		bsf		fails			; HIBA-jelzés a FÕ-PROGRAM számára!
		return				; NINCS VÁLTOZÁS----> akkor itt semmi dolgunk!!
;
;================================				
speed_dir_changed_@EngMode;======
		movfw	cmd1			; végül ezt felveszem, és...
		movwf	spd.dir_cmd		; ... az ÚJ/AKTUÁLIS  SPEED-DIR  érték ebben van megõrizve!!	  Formája: 1-dir-s0-s4---s3-s2-s1-s0
		nop
;-STOP--------- STOP-ok lerendezése ----------------STOP-----		
		andlw	b'00011100'		; az 1. sebességlépéstõl megjelenõ sebesség-bitek kimaszkolása (step>=1)
 		btfss	ZERO			; ugrás, ha ezek a bitek nullák, tehát valamelyik STOP-parancs jött!
		goto	no_STOP_@EngMode; elugrás, ha valódi sebesség-bájt (4...31, azaz 1...28 sebességlépés) jött, nem pedig STOPs!!!!
;********************************
		clrf	new_speed		; mivel STOP jött, nullázzuk az ÚJ sebesség-lépés-értéket...		
		btfss	cmd1,1			; ugrás az EMERGENCY-STOP végrehajtáshoz !
		goto	spd_ZERO_nomore_acce.dece_@EM; NORMÁL-STOP érkezett: ilyenkor az ENGINEERING-üzemben tartjuk a pillanatnyi sebességet!!
;................................
	MAKRO_101	em_STOP			; AZONNAL NULLÁt ir a "motorPWMduty"-ba és a "motorPWMctrl"<5:4> bitjére!!!!...
		nop						; ...és az átirásokat is megteszi (irányváltást nem vesz figyelembe!)!
		return				;===> aztán pedig visszamegy a fõprogramba a "CALL packet_exec" meghivás alá !!!!!
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Node bazzgi: az ÉN vezérlõmtõl ide sosem érkezhet ilyen "saját-cimre-szóló EM-STOP parancs"! Mivel a vezérlõm csak "BROADCAST-EM-STOP"-ot ad ki!
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
spd_ZERO_nomore_acce.dece_@EM	;===>ilyenkor a jelenlegi sebességet kell tartanunk, vagyis már nincs gyorsulás/lassulás!!!!
		movfw	step_cntr.256	; ebben van a jelenlegi PILLANATNYI "speed/step.256" érték a lassitási/gyorsitási szakasz folyamán, ezt most...
		movwf	new_speed.256	; ...ide áttöltjük mint új elérendõ cél-sebességet-->igy az "acc.dec_spd.load_ctrl_@EnginMode"-rutinban majd...
		nop		; ...azonosnak találva a két értéket úgy érzékeli hogy elérte a cél-sebességet, vagyis nem fog tovább gyorsítani/lassítani!!!!
		goto	finish_exec_speed.dir_@EM	; és ugrás az itteni befejezéshez===>> nem kell további vizsgálat!!
;************************************************
no_STOP_@EngMode;------------ tényleges sebességlépés és az ehhez tartozó ACCE/DECE-ráta számitása -----------------------
		movlw	HIGH(acce.dece_rate_tabla_forEngMode)	; ==0F
		movwf	FSR1H
		movlw	LOW(acce.dece_rate_tabla_forEngMode)	; ==B0. Mert a tábla 0FB0-tól indul!	
		movwf	FSR1L
		movfw	cmd1
		andlw	b'00011111'	; kimaszkolom az átrendezés utáni tényleges sebesség-biteket.
		addlw	00fd		; tulajdonképpen 3-at vonok le, és igy jön ki a 00100 értékhez az 1. sebességlépés (1...28) !!
		movwf	new_speed	; lerakom. "new_speed" most: 1...28 lehet!!
		addlw	00ff		; még egyet levonok, mert a táblázat indexe a 0.-kal indul! 	
		addwf	FSR1L,f		; a kiolvasni kivánt helyre mutat...
		moviw	0[INDF1]	; ...és kiolvassuk az adott sebességlépéshez(1...28) tartozó "actual_accel.decel_rate"-értéket(30...03),...
		movwf	actual_accel.decel_rate	; ...majd ide le is tárolom, és még..
		movwf	acce.dece_timer		; ...ebbe a gyorsitás/lassitási idõzitõ-számlálóba is!!
;------------------------------------
		movlw	d'255'			; gyorsítás-igény(gomb jobbra forgatva==elõre-irány a vett parancsban) esetén idáig gyorsulhatunk!
		btfss	cmd1,6			; az irány-bit helye a parancsban: átugrás, ha elõre-irány(gyorsítás) jött.
		movlw	d'000'			; lassítás-igény(gomb balra forgatva==hátra-irány a vett parancsban) esetén idáig lassulhatunk!
		movwf	new_speed.256	; sebesség-végcélt ide letároljuk a vett parancsban kapott irány-bit alapján!!
;----------------------------------------
finish_exec_speed.dir_@EM;---------------
		clrf	new_speed.256_@dirchg	; óvatosságból ezt még nullázzuk.
	MAKRO_101	calculate_target_mV
	MAKRO_101	speed.load_control_byPDFF
		return				;===> visszamegy a fõprogramba a "CALL packet_exec" meghivás alá !!!!!
;
;===================================================================================================
;========= ------>> SEBESSÉG-feldolgozás Mozdonyvezetõ Üzemmódban 1.lapon VÉGE <<------ ============
;===================================================================================================
;
;
;
;
;~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
;CONFIG-VARI CONFIG-VARI CONFIG-VARI-> az 1.lapon <-CONFIG-VARI CONFIG-VARI CONFIG-VARI CONFIG-VARI 
;---CONFIG-VARI ---- a CONFIG-VARIABLEkat akarom itten elérni irásra és olvasásra ---- CONFIG-VARI 
;_________________________________________________________________________________________________
exec_config_variable_on11page
		bcf		cv6byt		; elõzetes jelzés: 0==>5 byte hosszú parancs jött
		movlw	03
		subwf	cmd_qty,w	; f-w= cmd_qty - 03 --> W=0 (5 bájtos parancs) vagy W=1 (6 bájtos parancs) lehet
		btfsc	ZERO	
		goto	cmd5byt		; 5 bájtos parancs jött
		addlw	00ff
		btfss	ZERO		; átugrás, ha 6 bájtos parancs jött
		goto	CVunidentified	; HIBÁS jött: túl-kevés vagy túl-sok !
;................................
		bsf		cv6byt		; jelzés: 1==>6 byte hosszú parancs jött
cmd5byt	btfsc	cmd1,4		; a 4. bit nulla kell legyen, mert CSAK a LONG-FORMÁt fogadom el!!
		goto	CVunidentified	; HIBÁS jött: nem nulla a 4. bit a CMD1-ben !
;===================== elágaztatás SPECIÁLIS MÛVELETEKhez ===========
		incf	cmd2,w		; vajjon a CV256-os cimre történne mûvelet?----> ha igen, akkor ez nem igazi CONFIG-VARY-mûvelet lesz, hanem SPEC!
		btfsc	ZERO		; átugrás, ha NEM a CV256-ra lesz mûvelet----> TOVÁBB!
		return			;==> a SPECIÁLIS MÛVELETEK itten azonban kimaradnak!!!!!!!!
;====================================================================
;====================================================================
real_CV_commands
;--------------------- itt jön az ÁLLÁS-vizslatás ------------
	banksel	motorPWMbank
		movf	motorPWMduty,f	; NULLA a PWM(MSB) értéke ??
	banksel	INDF
		btfss	ZERO		; CSAK akkor lesz configolás, ha NULLA a PWM(MSB)-KITÖLTÉS !
		goto	sped_notZERO; különben hibajelzés !
;::::::::::::::::::::::::::::
	banksel	motorPWMbank
		movfw	motorPWMctrl
	banksel	INDF
		andlw	b'00110000'	; ez itt a 2db LSB-bit maszkja
		btfss	ZERO		; CSAK akkor lesz configolás, ha NULLA a PWM(LSB)-KITÖLTÉS is !
		goto	sped_notZERO; különben: hibajelzés NÉLKÜL sima RETURN!!	
;::::::::::::::::::::::::::::		
		movlw	b'00001111'
		andwf	effect_BITs,f	; az F1...F4/F9...F12-vel kapcsolt effekteket kikapcsoljuk...---> és kilépéskor NEM kapcsoljuk vissza!! 
		movlw	b'00001111'
		andwf	F5_F12_cmd,f	; ...és ezt itt jelezzük is!	
;------------------------------>; ésmostaztán az alábbiakban tényleg KIkapcsoljuk a lámpákat:
	banksel	lampsPINbank		; elõször is: KIkapcsoljuk a FÕLÁMPÁKAT.
		bsf		RHTlampsPIN		; sima kikapcsolás az RA0-on...
		bsf		LFTlampsPIN		; ...és az RA1-en, majd...
	banksel	DCC_bank
		clrf	RHTlumin_ACTUAL	; ...ezt törölni a JOBB-LÁMPÁK SOFT-PWM-hez,...
		clrf	LFTlumin_ACTUAL	; ...ezt törölni a BAL-LÁMPÁK SOFT-PWM-hez,...
		clrf	lumin_cntr		; ...és ezt is.
	banksel	INDF
		bcf		SlowFadeON_active	; azután ezt töröljük,...	
		bcf		SlowFadeOFF_active	; ...és ezt is töröljük.	 
		clrf	SlowFade_cntr		; a számlálót pedig alapra állitjuk.
;	
		btfsc	serviceMODE	; a LOKMAUS-2/MULTIMAUS-féle SERVICE-MÓDú CV-programozáskor a tápot rögtön le is kapcsolja a beirás után,...
		goto	$+6			; ...igy az alábbi várakozások miatt a tényleges irásig el sem jutna!!!!!!!!
		call	msec_600_11	; és még egy kis várakozás a BLINKY-vel induló villogtatás elõtt!
		call	msec_600_11
		call	msec_100_11
		call	msec_100_11
		call	msec_100_11
;--------------------- itt jön a parancs-szétválasztás -------
		lsrf	cmd1,w
		lsrf	WREG,w		; mûvelet-biteket(CC) alulra tolni
		andlw	b'00000011'	; maszk a mûvelet-bitekhez
		brw
		goto	CVunidentified	; HIBA: CC==00 volt a CMD1-ben --> reserved for future use
		goto	CV_verify	; "01" volt a két bit
		goto	CV_bits		; "10" volt a két bit
		goto	CV_write	; "11" volt a két bit
;
;---------------------------------------------------------------------------
;----------------------------------  WRITE BYTE  ---------------------------
;---------------------------------------------------------------------------
CV_write
		btfsc	serviceMODE		; vajjon SZERVIZ-módú CV-kezelésbõl érkezünk ide? Átugrás, ha normál POM-módú CV-kezelésbõl jövünk!
		goto	$+4		; SZERVIZ-módú CV-kezelés esetén már megvolt a duplikált-parancs vizsgálat(VER és WRT esetén is), nem kell mégegyszer!!
		call	cv_second_rxd	; megkisérlem mégegyszer venni ugyanazt a CV-parancsot!!!!
		btfsc	fails			; továbbugrás, mert minden rendben a második vétellel
		goto	CV_second_error	; HIBÁS vagy NEM-AZONOS a második vétel ==> óvatosságból kimegyek a CV-IRÁSból!
;
;---------- elõbb még ellenõrizzük a CV1(prim addr) és CV17(ext addr-MSB) értékét----
		movfw	cmd2			; a CV-CIM-et tartalmazza --> ez már a tényleges DATAEEPROM-beli cim--> 00...FE (CV1...CV255)!!
		btfss	ZERO			; vajjon==0, vagyis a CV1-et szándékozunk irni?	Átugrás, ha igen.
		goto	not_CV1_write	; de nem a CV1-et---> további ellenõrzés!
;................................
		btfsc	cmd3,7			; ezt szándékozunk beirni. És vajjon dec127-nél nagyobbat akarunk a CV1-be beirni? Átugrás, ha nem nagyobbat.
		goto	CV1_write_failed	; HIBA---> CV1 a multifunkciós-egy-bájt-cimzett dekódereknél csak 0...127 között szabványos!!!!	
		goto	continue_CVwrite	; belül van---> be lehet irni!	
not_CV1_write;...................
		xorlw	LOW(ADV_adr)	; CV17(extended-address MSB-bájt) cime.
		btfss	ZERO			; vajjon==16, vagyis a CV17-et szándékozunk irni? Átugrás, ha igen.	
		goto	continue_CVwrite; de nem a CV17-et---> CV-irás folytatása.
;................................
		movfw	cmd3			; CV17-et szándékozunk beirni.
		addlw	00ff-00e7		; ----> És vajjon #C0...#E7 közöttit(including) akarunk a CV17-be beirni?
		addlw	00e7-00c0+0001
		movfw	cmd2			; cimet újra felvesszük a W-be.
		btfsc	CARY			; fent egy ügyes tartományon-belüli-vizsgálat volt: vajjon CIM-MSB= #C0...#E7(including)? Átugrás, ha kivül van.	
		goto	continue_CVwrite	; belül van---> be lehet irni!
		goto	CV17_write_failed	; HIBA---> CV17 a multifunkciós-két-bájt-cimzett dekódereknél csak #C0...#E7 között szabványos!!!!
;-------------------- innen lesz a tényleges beirás -------------
continue_CVwrite;............
		movfw	cmd2		; felvesszük "W"-be az írandó CV-CIM-et---> ez már a tényleges DATAEEPROM-beli cim--> 00...FE (CV1...CV255)!!
	banksel EECON1															
		movwf 	EEADRL
	banksel	INDF
		movfw	cmd3		; ezt kell beirni!
CVwr.6
	MAKRO_101	eedatwrite	; ==> megtörténik a beirása!! Eközben az EEADRL eggyel továbblépett!
		btfss	cv6byt		; átlépi, ha 6 bájtos a parancs == még egy beirandó bájt van!
		goto	write_ready
;----------------------------
		movfw	cmd4		; ezt kell még beirni
CVwr.7
	MAKRO_101	eedatwrite	; ==> megtörténik a beirása!!
;
;____________________________________
;%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
write_ready;%%%%%%%%%%%%%%%%%%%%%%%%%
		call	refresh_RAM			; bizonyos RAM-regiszterek felfrissitése!(akár volt rájuk irás/akár nem)		
;:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
cont_write_ready;................
		call	basic_acknoledge; most elõször egy 6msec-os áramimpulzust a sinre -- ha engedélyezett!
		btfsc	serviceMODE		; vajjon SZERVIZ-módú CV-kezelésbõl érkezünk ide? Átugrás, ha normál POM-módú CV-kezelésbõl jövünk!
		return		; SZERVIZ-módú CV-irás esetén kimarad a villantásos nyugtázás, mert úgysem lenne rá idõ, mivel a LOKMAUS lekapcsolja a tápot!!
;::::::::::::::::::::::::::::
		bcf		cvsame		; jelzés a késleltetéshez: 600 msec legyen!
		movlw	01			; 1-szer villantja lassan elsõ-hátsó lámpákat!
		movwf	cntr2
		goto	blinky_11	; ===>(RETURN onnan)
;
;-------------------------------------------------------------------------
;--------------------------------  VERIFY BYTE  --------------------------
;-------------------------------------------------------------------------
CV_verify; ---->>VERIFY-t a LOKMAUS-2-rõl nem lehet kiadni, igy ide onnan el sem juthatik!!!!
		movfw	cmd2		; felvesszük "W"-be az ellenõrizendõ CV-CIM-et---> ez már a tényleges DATAEEPROM-beli cim--> 00...FE (CV1...CV255)!!
	MAKRO_101	eedatread_one	; az elsõ ellenõrizendõ bájt a W-ben. Eközben az EEADRL eggyel továbblépett!
		xorwf	cmd3,w		; igy hasonlitom össze.
		btfss	ZERO		; átugrás, ha teljesen AZONOS volt.
		goto	verify_error; már az elsõ(vagy egyetlen) bájt is NEM-AZONOS (8db gyors villantás)--> a másodikat már nem is nézem!
;............................	
		btfss	cv6byt		; átlépi, ha 6 bájtos a parancs == még egy ellenõrizendõ bájt van!
		goto	cv_same_11	; ---> az egyetlen bájt OK.
;................................
	MAKRO_101	eedatread_many	; a második ellenõrizendõ bájt a W-ben.
		xorwf	cmd4,w			; igy hasonlitom össze.
		btfss	ZERO			; átugrás, ha ez is teljesen AZONOS volt.
		goto	verify_error	; csak a második bájt NEM-AZONOS (8db gyors villantás)!
cv_same_11;::::::::::::::::::::::
		call	basic_acknoledge; most elõször egy 6msec-os áramimpulzust a sinre -- ha engedélyezett!
		bcf		cvsame			; jelzés a késleltetés-idõhöz: AZONOS volt!
		movlw	03				; 3-szor villantja lassan elsõ-hátsó lámpát, ha azonos!
		movwf	cntr2
blinky_11;-----------------------
		movlw	max_lamp_lumin	; a maximális fényerõ PWM-értékének...
	banksel	DCC_bank
		movwf	RHTlumin_ACTUAL	; ...betöltése ide a soft-PWM-es JOBB-FÕLÁMPÁK teljes kigyújtásához!!
		movwf	LFTlumin_ACTUAL	; ...betöltése ide a soft-PWM-es BAL-FÕLÁMPÁK teljes kigyújtásához!!
		clrf	lumin_cntr		; FIGYELEM!!==> fentiek tök feleslegesek, mivel a "cv_delay_11" KIKAPCSOLT-IRQ-val fut!!!!!!!!	EZÉRT:-->...
		nop
	banksel	lampsPINbank		; ...--> most csak simán BEkapcsoljuk a FÕLÁMPÁKAT(vagyis nincs se-SOFT se-HARD PWM!).
		bcf		RHTlampsPIN		; sima BEkapcsolás az RA0-on(negált vezérlés: a PIN húzza földre a SOURCE-kat!)...
		bcf		LFTlampsPIN		; ...és az RA1-en is.
;::::::::::::::::::::::::::::::::
blinky_11_loop;..................
	banksel	INDF
	MAKRO_101	forward_normal_fromBLINKY	; ELÕRE-irány beállitása(függetlenül a CV29/0.bit állapotától)!!
	banksel	INDF
		call	cv_delay_11		; a beállitott késleltetés futtatása!
;
	MAKRO_101	backward_normal_fromBLINKY	; HÁTRA-irány beállitása(függetlenül a CV29/0.bit állapotától)!!
	banksel	INDF
		call	cv_delay_11		; a beállitott késleltetés futtatása!
;
		decfsz	cntr2,f			; átugrik, ha vége a villogtatásnak.
		goto	blinky_11_loop
;::::::::::::::::::::::::::::::::
;
;--------------------------------
;--------------------------------
restore_original_Dir.Lamp;-------
restore_Direction;:::::::::::::::
	banksel	INDF
		btfss	actual_dir		; melyik irány volt érvényes eredetileg? Átugrás, ha az elõre-irány.
		goto	dir_was_backward
;................................
dir_was_forward	;................--> elõre irány és ezzel az elsõ lámpák visszaállitása is.
	MAKRO_101	change_dir_forFORWARD_byHARDVER	; a 0.lapon lévõ hardveres irányváltó-rutin meghívása(CONSIST és FWD/REV-vizsgálattal)!
		goto	restore_MainLamps
;................................
dir_was_backward;................--> hátra irány és ezzel a hátsó lámpák visszaállitása is.
	MAKRO_101	change_dir_forBACKWARD_byHARDVER; a 0.lapon lévõ hardveres irányváltó-rutin meghívása(CONSIST és FWD/REV-vizsgálattal)!	
		goto	restore_MainLamps
;::::::::::::::::::::::::::::::::
restore_MainLamps;***************	
	banksel	lampsPINbank		; --> elõször is: KIkapcsoljuk a FÕLÁMPÁKAT.
		bsf		RHTlampsPIN		; elõször sima kikapcsolás az RA0-on(negált vezérlés!)...
		bsf		LFTlampsPIN		; ...és az RA1-en, majd...
	banksel	DCC_bank
		clrf	RHTlumin_ACTUAL	; ...ezt törölni a JOBB-lámpák SOFT-PWM-hez,...
		clrf	LFTlumin_ACTUAL	; ...ezt törölni a BAL-lámpák SOFT-PWM-hez,...
		clrf	lumin_cntr		; ...és ezt is.
	banksel	INDF
		bcf		SlowFadeON_active	; azután ezt töröljük,...	
		bcf		SlowFadeOFF_active	; ...és ezt is töröljük.	 
		clrf	SlowFade_cntr		; a számlálót pedig alapra állitjuk.
		nop
		btfss	MAIN_ON.OFFbyDCC; eredetileg a FÕfények be- vagy kikapva voltak? Átugrás, ha BEkapcsolva voltak.
		return					; ÁMDE: a FÕfények KIkapcsolva voltak--> akkor így is maradnak!!
;................................
	MAKRO_101	MainLampONfromRESTORE; FÕLÁMPÁK visszakapcsolása SLOW-FADE-ON módon!!!!
		return
;*************************************
;
;--------------------------------
;-----------------------------------------------------
cv_not_same_11;.............................	
		bsf		cvsame		; jelzés a késleltetés-idõhöz: NEM AZONOS !
		movlw	08			; 8-szor villantja gyorsan elsõ-hátsó lámpát, ha nem azonos!
		movwf	cntr2
		goto	blinky_11	; --->RETURN onnan!!
cv_delay_11;---------------------------------------------
		btfss	cvsame		; AZONOS/NEM-AZONOS jelzõ
		goto	msec_600_11	; késleltetés AZONOS esetén-->(RETURN onnan)
		call	msec_100_11	; 100usec késleltetés NEM-AZONOS esetén...
		goto	msec_100_11	; ...és mégegyszer 100usec késleltetés NEM-AZONOS esetén(összesen 200usec)-->(RETURN onnan)
;
;---------------------------------------------------------------------------
;---------------------------  BIT OPERATION  -------------------------------
;---------------------------------------------------------------------------
CV_bits; ---->>CV-BIT-et a LOKMAUS-2-rõl nem lehet kiadni, igy ide onnan el sem juthatik!!!!
		movfw	cmd3		; ez az elsõ(vagy egyetlen) DATA-bájt a parancsban.
		andlw	b'11100000'
		xorlw	b'11100000'	; felsõ 3 bit= 111 kell legyen.
		btfss	ZERO
		goto	CVunidentified	; HIBÁS jött: nem 111 a felsõ 3 bit a CMD3-ban!
;................................
		btfss	cv6byt		; átlépi, ha 6 bájtos a parancs == még egy BIT-es bájt van!
		goto	WRorVER	; --->csak 5-bájtos.
		movfw	cmd4		; ez a második DATA-bájt a parancsban.
		andlw	b'11100000'
		xorlw	b'11100000'	; felsõ 3 bit= 111 kell legyen ebben is.
		btfss	ZERO
		goto	CVunidentified	; HIBÁS jött: nem 111 a felsõ 3 bit a CMD4-ben!
;................................
WRorVER	btfss	cmd3,4		; elég ebben (a CMD3-ban) lekérdezni, mert a mûvelet MINDKÉT bájtra AZONOS!!
		goto	cv_bit_verify
		goto	cv_bit_write
;
;------------------------------------- bit write ---------------------
cv_bit_write
		btfsc	serviceMODE		; vajjon SZERVIZ-módú CV-kezelésbõl érkezünk ide? Átugrás, ha normál POM-módú CV-kezelésbõl jövünk!
		goto	$+4		; SZERVIZ-módú CV-kezelés esetén már megvolt a duplikált-parancs vizsgálat(VER és WRT esetén is), nem kell mégegyszer!!
		call	cv_second_rxd	; megkisérlem mégegyszer venni ugyanazt a CV-parancsot!!!!
		btfsc	fails			; továbbugrás, mert minden rendben a második vétellel
		goto	CV_second_error	; HIBÁS vagy NEM-AZONOS a második vétel ==> óvatosságból kimegyek a CV-IRÁSból!
;---------- elõbb még ellenõrizzük a CV1(prim addr) és CV17(ext addr-MSB) értékét----
		movfw	cmd2			; a CV-CIM-et tartalmazza --> ez már a tényleges DATAEEPROM-beli cim--> 00...FE (CV1...CV255)!!
		btfsc	ZERO			; vajjon==0, vagyis a CV1-et szándékozunk irni?	Átugrás, ha nem nulla.
		goto	CV1_BITwrite_failed	; HIBA---> CV1-et BIT-irás módon NE irhassuk!!!! DEDEDE--> ezt az én központom ki sem küldi!!!!!!!!	
;....................................
		xorlw	LOW(ADV_adr)	; CV17(extended-address MSB-bájt) cime.
		btfsc	ZERO			; vajjon==16, vagyis a CV17-et szándékozunk irni? Átugrás, ha nem azt.
		goto	CV17_BITwrite_failed; HIBA---> CV17-et BIT-irás módon NE irhassuk!!!!
;....................................
		movfw	cmd2
		xorlw	LOW(ADV_adr)+1	; CV18(extended-address LSB-bájt) cime.
		btfsc	ZERO			; vajjon==17, vagyis a CV18-at szándékozunk irni? Átugrás, ha nem azt.
		goto	CV18_BITwrite_failed; HIBA---> CV18-at BIT-irás módon NE irhassuk!!!!
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
		movfw	cmd2		; cím felvéve a W-be!!!!
;-------------------- innen lesz a tényleges BIT-beirás -------------
		nop					; ideérve: "W" a BIT-irandó CV-CIM-et tartalmazza--> ez már a tényleges DATAEEPROM-beli cim--> 00...FE (CV1...CV255)!!
	MAKRO_101	eedatread_one	; behivom W-be az elsõ BIT-manipulálandó bájtot...(közben az EEADRL a következõ bájtra továbblépett!)
		movwf	akku1		; ...és letárolom.
		movfw	cmd3		; elõször ezen kell kalkulálni a BIThelyet...
		call	cv_bit_calc	; ...BIThely kalkuláló rutin: AKKU2-ben az lesz 1-es, amelyiket irni kell!	
		movfw	akku1		; letároltat visszahivom: W= ezen a bájton kell BIT-eljárni.
		btfss	cmd3,3		; ha BIT=1 kell legyen, akkor átugrás,...
		goto	cvbit03
;............................		
		iorwf	akku2,w		; ...ezért OR a W-vel(amin eljárunk), és igy: W= kijelölt bit==1(többi változatlan)---> ezt kell visszairni!
		goto	cvbit_13
;............................
cvbit03	comf	akku2,f		; ámde BIT=0 kell legyen...
		andwf	akku2,w		; ...ezért AND a W-vel(amin eljárunk), és igy: W= kijelölt bit==0(többi változatlan)---> ezt kell visszairni!
cvbit_13;....................
		movwf	cmd3	; és VISSZAIRJUK ide a megváltoztatott BIT-tel---> ha esetlegesen a 1825-ös hang-IC-hez kéne majd átküldeni!!!!!!!!
	banksel EECON1
		decf  	EEADRL,f	; hogy visszaálljon a szükséges DATAEEPROM-cim. (az elõbbi olvasás eggyel léptette)
	banksel	INDF
CVwr.8
	MAKRO_101	eedatwrite	; ==> megtörténik W-bõl a beirása!! Közben az EEADRL a következõ bájtra továbblépett!
		btfss	cv6byt		; továbbugrás, ha 6 bájtos a parancs.
		goto	write_ready	; csak 1 bájton kellett BITet-irni--> REFRESH-RAM + ACKNOWLEDGE + 1db 600 msec-os villantás lesz, és onnan RETURN !!
;............................
	MAKRO_101	eedatread_many	; behivom W-be a manipulálandó második BIT bájtot...(közben az EEADRL a következõ bájtra továbblépett!)
		movwf	akku1		; ...és letárolom.
		movfw	cmd4		; másodszor ezen kell kalkulálni a BIThelyet...
		call	cv_bit_calc	; ...BIThely kalkuláló rutin: AKKU2-ben az lesz 1-es, amelyiket irni kell!	
		movfw	akku1		; letároltat visszahivom: W= ezen a bájton kell eljárni.
		btfss	cmd4,3
		goto	cvbit04
;............................		
		iorwf	akku2,w		; BIT=1 kell legyen, ezért OR a W-vel(amin eljárunk), és igy: W= ezt kell visszairni!
		goto	cvbit_14
;............................
cvbit04	comf	akku2,f		; BIT=0 kell legyen...
		andwf	akku2,w		; ...ezért AND a W-vel(amin eljárunk), és igy: W= ezt kell visszairni!
cvbit_14;....................
		movwf	cmd4	; és visszaírjuk de feleslegesen: a hang-IC-ben egyszerre csak 1db bájtot manipulálunk!!!!
	banksel EECON1
		decf  	EEADRL,f	; hogy visszaálljon a szükséges DATAEEPROM-cim. (az elõbbi olvasás eggyel léptette)
	banksel	INDF
CVwr.9
	MAKRO_101	eedatwrite	; ==> megtörténik W-bõl a beirása!! Közben az EEADRL a következõ bájtra továbblépett!
		goto	write_ready	; --> REFRESH-RAM + ACKNOWLEDGE + 1db 600 msec-os villantás lesz, és onnan RETURN !!
;
;------------------------------------- bit verify -------------------------------------------
cv_bit_verify
		movfw	cmd2		; cím felvéve a W-be!!!!
		nop					; ideérve: "W"-ben az ellenõrizendõ CV-CIM van---> ez már a tényleges DATAEEPROM-beli cim--> 00...FE (CV1...CV255)!!
	MAKRO_101	eedatread_one	; behivom W-be az ellenõrizendõ elsõ BIT-bájtot...(közben az EEADRL a következõ bájtra továbblépett!)
		movwf	akku1		; ...és letárolom.
		movfw	cmd3		; elõször ezen kell kalkulálni a BIThelyet...	
		call	cv_bit_calc	; ...BIThely kalkuláló rutin: AKKU2-ben az a bit lesz 1-es, amelyiket ellenõrizni kell!	
		movfw	akku1		; letároltat visszahivom: W= ennek a bájtnak a bitjét kell ellenõrizni
		andwf	akku2,w		; AND a BITmintával
		btfss	ZERO		; átugrás, ha az eredmény NULLA, tehát a kérdéses BIT a bájtban=0
		goto	cvbit13		; eredmény NEM nulla, tehát a kérdéses BIT a bájtban=1
;............................
		btfsc	cmd3,3		; ugrás, mert OK: 0-nak is kell lennie a kiküldött parancs szerint!
		goto	verify_error; már az elsõ BIT NEM-AZONOS: 1-nek tippeltem a kiküldött parancsban: 8 gyors villantás, és a második nem érdekel!
;............................
		goto	cv_OK		; elsõ BIT rendben: 3 lassú villantás lesz majd, de most tovább.
;............................
cvbit13	btfss	cmd3,3		; ugrás, mert OK: 1-nek is kell lennie a kiküldött parancs szerint!
		goto	verify_error; már az elsõ BIT NEM-AZONOS: 0-nak tippeltem a kiküldött parancsban: 8 gyors villantás, és a második nem érdekel!
;............................
cv_OK	btfss	cv6byt		; továbbugrás, ha 6 bájtos a parancs.
		goto	cv_same_11	; csak 1 bájton kellett BITet-ellenõrizni--> 3 lassú villantás lesz, és onnan RETURN !!
;............................
	MAKRO_101	eedatread_many	; behivom W-be az ellenõrizendõ második BIT-bájtot...(közben az EEADRL a következõ bájtra továbblépett!)
		movwf	akku1		; ...és letárolom.
		movfw	cmd4		; másodszor ezen kell kalkulálni a BIThelyet...	
		call	cv_bit_calc	; ...BIThely kalkuláló rutin: AKKU2-ben az a bit lesz 1-es, amelyiket ellenõrizni kell!	
		movfw	akku1		; letároltat visszahivom: W= ennek a bájtnak a bitjét kell ellenõrizni
		andwf	akku2,w		; AND a BITmintával
		btfss	ZERO		; átugrás, ha az eredmény NULLA, tehát a kérdéses BIT a bájtban=0
		goto	cvbit14		; eredmény NEM nulla, tehát a kérdéses BIT a bájtban=1
;............................
		btfsc	cmd4,3		; ugrás, mert OK: 0-nak is kell lennie a kiküldött parancs szerint!
		goto	verify_error; a második BIT NEM-AZONOS: 1-nek tippeltem a kiküldött parancsban: 8 gyors villantás!
;............................
		goto	cv_same_11	; második BIT is rendben: 3 lassú villantás lesz.
;............................
cvbit14	btfss	cmd4,3		; ugrás, mert OK: 1-nek is kell lennie a kiküldött parancs szerint!
		goto	verify_error; a második BIT NEM-AZONOS: 0-nak tippeltem a kiküldött parancsban: 8 gyors villantás!
;............................
		goto	cv_same_11	; második BIT is rendben: 3 lassú villantás lesz, és onnan RETURN !!
;
;-------------------------------------------------------------------------
;-------------------------------------------------------------------------
CV_second_error		; hibajelzés: CV-irás parancsnál hibás/nem-azonos második vétel.
CV1_write_failed	; hibajelzés: CV1-et NEM 0...127 közötti értékkel akartuk irni.
CV1_BITwrite_failed	; hibajelzés: CV1-et BIT-módban akartuk irni.
CV17_write_failed	; hibajelzés: CV17-et NEM #C0...#E7 közötti értékkel akartuk irni.
CV17_BITwrite_failed; hibajelzés: CV17-et BIT-módban akartuk irni.
CV18_BITwrite_failed; hibajelzés: CV18-at BIT-módban akartuk irni.
		bsf		cvsame		; jelzés a késleltetés-idõhöz: GYORS VILLANTÁSOK !
		movlw	d'20'		; 20-szor villantja gyorsan az elsõ-hátsó lámpát, ha állunk, vagy irásnál a MÁSODIK VÉTEL sikertelen!!
		movwf	cntr2
		goto	blinky_11	; --->RETURN onnan!!
verify_error
		goto	cv_not_same_11	;----> 8db gyors villantás a BYTE/BIT--VERIFY-NOT-OK esetekben!--->RETURN onnan!!
sped_notZERO		; HIBA VAN: nem áll a jármû.
CVunidentified		; HIBA VAN: nem azonositott parancs.
		bsf		fails		
		return
;
;-------------------------------------------------------------------------	
;--------------------------------- CV-RUTINOK ----------------------------
;-------------------------------------------------------------------------		 
;-----------------------------------------------------------------------
cv_second_rxd		
	banksel	DCC_bank
		btfss	packet_ready	; jött az IRQ-ban már újabb/azonos érvényes paket?
		goto	$-1			; itt várok, amig az IRQ újra összeszed egy teljes parancsot!
	MAKRO_101	identity_check_and_refill	; "equal_rx"==1, ha azonos. Visszatérve a "BCF packet_room_free" is megtörtént, és INDF-bank van!!
	banksel	DCC_bank
		btfss	equal_rx	; átugrás, ha AZONOS.
		goto	not_the_same
;............................
	banksel	INDF
		bcf		fails
		return		; ha AZONOS-> FAILS-flag==0.
;....................
not_the_same;........
	banksel	INDF
		bsf		fails
		return		; ha NEM-AZONOS-> FAILS-flag==1.					 
;-----------------------------------------------------------------------
;-----------------------------------------------------------------------
cv_bit_calc	;----------- ez a rutin a beérkezõ W-bõl(CMD3/CMD4)---> W= "xxxxxyyy" alakból: AKKU_2= "00010000" alakút csinál, ahol...
			;----------- az 1-es azon a bithelyen van, amit az "yyy" megadott. (yyy= 000...111) 
		clrf	akku2		; elõkészités	
		andlw	b'00000111'	; kimaszkolom: hányadik (0...7) bitrõl van szó ?
		addlw	01			; a helyes mûködéshez ezt szükséges hozzáadni,...
		movwf	cntr_cv		; ...és letenni a shiftelés-számlálóba
		bsf		CARY		; elõször egy darab 1-es menjen bele
cvshift	rlf		akku2,f
		bcf		CARY		; utána már MINDIG 0 menjen bele
		decfsz	cntr_cv,f	
		goto	cvshift	 
		return				; lejáratkor: AKKU_2-ben az a bit lesz 1-es, amelyiken majd a BIT-mûveletet kell végezni !!
;-----------------------------------------------------------------------
;-----------------------------------------------------------------------
basic_acknoledge	;----------- ez a rutin egy 6 msec-os áramimpulzust küld ki a vágányra, nyugtázva az alábbiakat:
					; CVverify-OK mûveletek után, CVwrite után, Decoder-Control ack-igény esetén(00001111)
		btfsc	serviceMODE
		goto	ackSVCmode	; SZERVIZ-MÓDban MINDENKÉPPEN lesz egy 6msec-os áramimpulzus a sinen!
;............................
		btfss	enabBASIC_ack
		return		; VISSZA---> NEM szerviz-mód és nincs engedélyezve az ilyen nyugtázás!
;----------------------------
ackSVCmode;..................
BASIC_ack_enabled;...........		
		movfw 	INTCON				
		movwf 	intcon_temp	; COMMON-bankban van!
		bcf   	INTCON,GIE	; INTCON minden bankban elérhetõ!!!
		btfsc 	INTCON,GIE	;mert a BCF alatt is jöhet megszakitás, és annak vége 1-re teszi a GIE-t!
		goto  	$-2
	banksel	INDF
		;movf	TMR2,f		; önmagát visszairom, ettõl a prescaler-je TÖRLÕDIK, igy 16usec idõt nyerek a következõ 7 mûveletre,...
							; mielõtt átfordulna a TMR2, amennyiben éppen 255 van/volt benne!!!!
		movlw	d'256'-d'064'	; elõzõ csak az Fosc=4MHz és prescale=1:16 esetén volt(talán) igaz! Ezért inkább ez van helyette!
		movwf	TMR2		; 0,25us * 1:1 prescaler * 64--> 16usec, igy 16usec idõt nyerek a következõ 7 mûveletre,...
							; ...mielõtt azonos lenne a TMR2 a PR2(==#FF) regiszterrel!!!!		
		bcf		PIR1,TMR2IF	; TMR2 túlcsordulás-jelzés törlése.
	banksel	motorPWMbank
		movlw	00fe
		movwf	motorPWMduty	
	banksel	INDF					
		btfss	PIR1,TMR2IF	
		goto	$-1			; várunk egy új periódusra.	
		nop				; Most iródik be a CCPR1L-be az új(#FE) érték, amely kb. a teljes PWM-perióduson át tartja HI-n a lábat!
		call	basic_ack_6msec	; 6 msec kivárás.	
;
	banksel	motorPWMbank
		clrf	motorPWMduty	; a következõ periódusban iródik be a CCPR1L-be az új(#00) érték, amely végleg LO-ra kapcsolja vissza a lábat!
;
	banksel	DCC_bank		;-->alábbiak az IRQ fenti kikapcsolása miatt ajánlatosak!!!!
		clrf	packet_status	; új vétel elölrõl indul...
		bcf		pkt_room_free	; ...és lehet új vétel...
		bcf		equal_rx		; ...nomeg nem-azonos lesz.
		clrf	main_cntr.4msec	; ezt sem árt nullázni.
	banksel	INDF
		movfw 	intcon_temp		; ez a COMMON bankban van.
		movwf 	INTCON			; minden bankban elérhetõ!!
		return
;..................................................
basic_ack_6msec;...................................
	banksel	delay_cntr_bank
		clrf	delay_cntr_basic
		movlw	d'32'			; ezzel kb. 6,2msec az impulzus 16 MHz esetén!
		movwf	delay_cntr1		; külsõ ciklusszámláló: igy ez a ciklus= kb.6 msec-ig tart!
lup_ack	clrwdt					; muszáj.				
		decfsz	delay_cntr_basic,f
		goto	$-1
		decfsz	delay_cntr1,f
		goto	lup_ack
;................................
		return
;-----------------------------------------------------------------------
;-----------------------------------------------------------------------
;
;
;-----------------------------------------------------------------------
;---------------------- REFRESH-RAM indul ------------------------------
;=======================================================================
refresh_RAM	;----- ez a rutin a RAM-ban is létezõ EEPROM-másolatokat tölti fel az EEPROM-ból.
			; Meghivva: itt az INIC folyamán, és mindenfajta CV-IRÁSOK után is, valamint a CONSIST_CONTROL végrehajtásakor is!!!!
;
;::::::::::::::::::::::::::::::::::::::::==> most jön a konfigok(CV29/CV49) kitöltése!!!!
	banksel	INDF
		movlw	LOW(DECODER_config)
	MAKRO_101	eedatread_one
		movwf	cv_29
		movlw	LOW(GENERAL_config)
	MAKRO_101	eedatread_one
		movwf	cv_49
		movlw	LOW(PWM_mode)
	MAKRO_101	eedatread_one
	banksel	DCC_bank
		movwf	flags_forPWMmode
	banksel	INDF
		movfw	cv_49
	banksel	DCC_bank
		lslf	flags_forPWMmode,f	; 0. ... 6. bitek balra tolva megmaradnak
		lsrf	WREG,w				; "enabBEMFcontrol"-bit(from CV49:0.bit)---> CARY
		rrf		flags_forPWMmode,f	; "enabBEMFcontrol"-bit(CARY-bõl)--->7.bitre(enabBEMFctrl.1) + 0. ... 6. bitek visszakerülnek a helyükre.
	banksel	INDF
		movfw	cv_49				; ennek az EEPROMból lehozott confignak az 1.bitjén van a "DCCin_whichRAILfrom"-mutató,... 	
		btfsc	LOCDIR_norm.revd	; ...amit a CV29:0.bitje alapján...
		xorlw	DCCin_whichRAILfrom_mask	; ...(==00000010)szükség szerint kiforditunk(vagy nem),...
		movwf	cv_49				; ...de CSAK ide a RAM-ba!!!!	
;....................................
		movlw	LOW(packet_TO)		; CV11-en van.
	MAKRO_101	eedatread_one		
		movwf	TOtimer_preset
;....................................
		movlw	LOW(maxPWM_forLOfreq)	; CV115 kimásolása.
	MAKRO_101	eedatread_one
	banksel	DCC_bank
		movwf	motorPWM_@LOfreqPWM
	banksel	INDF
;
;::::::::::::::::::::::::::::::::::::::::==> az ABC-STOP-pal kapcsolatosak kialakitása és kitöltése jöhetne itt alább!!!!
;
		nop
;
;EEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEE==> kitöltés az EFFEKTEK-hez:
		clrf	effect_cntr			; alapról induljon.
		clrf	speed_dep_cntr		; és ez is alapról induljon.
		movlw	LOW(shift_forGYRA)	; CV112-rõl behozni.
	MAKRO_101	eedatread_one		; W-ben az aktuális eltolás értéke...		
		clrf	GYRA_pointerRHT		; ezt a pointert nullázni.
		movwf	GYRA_pointerLFT		; ...ezt a pointert pedig ennyivel elõretolni.
		bcf		GYRA_pointer_dirRHT	; alapból növekedésre a flaget.
		bcf		GYRA_pointer_dirLFT	; alapból növekedésre ezt a flaget is.
	banksel	DCC_bank
		clrf	RHTlumin_ACTUAL
		clrf	LFTlumin_ACTUAL
		clrf	lumin_cntr			; ezt is mindenképpen nullázni.
	banksel	INDF	
;eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee
;
;
;@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@====>>>>áttöltjük a RAM-ba a "mV.256_tabla"-t az EEPROMból, a "calculate_target_mV" gyorsabb futása érdekében!!
;
; Egyúttal ESETLEG redukáljuk is az EEPROM-beli táblát a kellõen lassú végsebesség elérése céljából, amennyiben a CV50-essel ez nem sikerült.
; És szükség esetén redukáljuk a CV10-et is, valamint a CV2(Vstart), CV5(Vhigh), CV6(Vmid) értékét is--> de mindet csak ide a RAM-ba!
;
; Úgy redukálunk, hogy 1:1 az arány az 1.sebességlépésnél, majd fokozatosan csökken ez a redukáló arány egészen a 28.sebességlépésig,...
; ...aholis: (redukRATE/255) lesz az arány!!!!		A redukció számítása az alábbi képlet alapján történik:
;
;		REDUKÁLT_target_mV = {[(redukRATE - mV@1.step) / (255 - mV@1.step)] * (EEPROM_target_mV - mV@1.step)} + {mV@1.step}
;								
; A KÉPLETBEN:
;		-- "REDUKÁLT_target_mV" = az így jelölt 28db alább kiszámított érték töltõdik a RAM-ba.
;		-- "redukRATE" = a CV114-bõl kiolvasott redukáló érték(amely azonos a 28. sebességhez tartozó "REDUKÁLT_target_mV"-tal).
;		-- "mV@1.step"	= a CV67-ben található érték: az 1.sebességlépéshez tartozó 'target_mV' --> ez az érték NEM lesz redukálva.
; 		-- "EEPROM_target_mV" = az EEPROM CV67...CV94 közötti részébõl kiolvasott 28db EREDETI 'target_mV' értéke.
;
;		A fenti egyenletet kissé átrendezzük az alábbi számításhoz:
;
;		REDUKÁLT_target_mV = {[(redukRATE - mV@1.step) * (EEPROM_target_mV - mV@1.step)] / (255 - mV@1.step)}  + {mV@1.step}
;
	banksel	INDF
		movlw	HIGH(mV.256_tabla_inRAM)
		movwf	FSR1H
		movlw	LOW(mV.256_tabla_inRAM)	; $00A0==2050 RAM-cimtõl kezdõdõen(1.bank!) ide töltünk át.
		movwf	FSR1L
		nop
		bcf		NEEDtgt.mVreduction	; --> elõzetesen feltételezzük: NEM lesz szükséges REDUKCIÓ a RAM-ba kitöltés során!
		movlw	LOW(reductionRATE_for_targetMVinRAM); --> a CV114-en van, értéke ITT: dec245.
	MAKRO_101	eedatread_one	; kiolvassuk a kívánt redukciós arányt,...
		movwf	akku1			; ...és ide eltesszük az alábbi számításokhoz--> "redukRATE".
		incfsz	WREG,w			; átugrás, ha a CV114-rõl letöltött érték azonos dec255-el--> tényleg NEM szükséges a REDUKCIÓ!! 
		bsf		NEEDtgt.mVreduction	; jelzés beállítása: KELL REDUKCIÓ a kitöltés során(mert a CV114 < dec255)!!
		nop
		movlw	LOW(mV.256_tabla)	; ==CV67.
	MAKRO_101	eedatread_one	; kiolvassuk W-be az 1.sebességlépéshez tartozó "target_mV"-értéket(mivel a tábla az 1.seb-lépéssel indul)...
		movwf	akku2			; ...és ide eltesszük az alábbi számításokhoz--> "mV@1.step"
		subwf	akku1,f			; AKKU.1= f-w= (AKKU.1 - W)= ["redukRATE" - "mV@1.step"] ===>> ez lesz az (innentõl már állandó) szorzandó!!
		nop  
		movlw	LOW(mV.256_tabla)	; innen kezdõdõen olvassuk ki a 28db redukálandó+áttöltendõ "target_mV"-értékeket.
	banksel EECON1
		movwf 	EEADRL			; újra rögzítjük a kiolvasási kezdõcímet(mert a fenti kiolvasás eggyel tovább léptette!).
		clrf	EEADRH			; ezt célszerû törölni.
	banksel	INDF
		movlw	d'28'			; ennyi darabot töltünk át a $00BB-ig.
		movwf	cntr2
;::::::::::::::::::::::::::::::::
loop_mV.transfer_toRAM;::::::::::
		movfw	akku1			; ez a szorzandó!--> ["redukRATE" - "mV@1.step"]
		movwf	multLSB			; idetéve.	
	MAKRO_101	eedatread_many	; beolvassuk az elsõ "target_mV"-ot W-be, majd a következõket is az EPROM-ból. EEADRL közben eggyel tovább lépett.
		btfss	NEEDtgt.mVreduction	; átugrás a REDUKCIÓ-számításhoz, amennyiben szükséges.
		goto	NOneedREDUCTION	; ÁMDE: nem kell redukció-->ELUGRÁS számítások nélkül!
;................................
		subwf	akku2,w		; W= f-w= (AKKU.2 - W)= (mV@1.step - EEPROM_target_mV)
		sublw	00			; W= lit-w= [00 - (mV@1.step - EEPROM_target_mV)]== [EEPROM_target_mV - mV@1.step] --> ez lesz a szorzó a W-ben!
	MAKRO_101	multiply_8x8; ==> eredmény a [multMSB:multLSB]-ben keletkezik--> de ez azonos a [divendMSB:divendLSB]-vel !!!!
		movfw	akku2		; W= "mV@1.step"
		sublw	.255		; W= lit-w= [255 - mV@1.step] --> ez lesz az osztó a W-ben: soha nem lehet nulla!
	MAKRO_101	divide_16by8; ==> eredmény in [divendLSB] illetve in [W]; maradék in [divendMSB]!!	0-val osztás/túlcsordulás nem fordulhat elõ!
		lslf	divendMSB,f	; a MARADÉK-ot 2-vel megszorzom...
		movfw	akku2		; W= "mV@1.step" újra.
		sublw	.255		; W= lit-w= [255 - mV@1.step] --> ez VOLT az osztó.	
		subwf	divendMSB,w	; ...és kivonom:  W= f-w= [(2*MARADÉK) - OSZTÓ] ===> ha (2*MARADÉK) >= OSZTÓ ---> CARY==1--->kerekités kell!
		clrw				; nem állítja el a fenti kivonásnál keletkezett CARRY-t!
		addwfc	divendLSB,f	; NAGYOBB/EGYENLÕ: a CARRY hozzáadásával felfelé kerekitem(vagy CY==0 esetén NEM) a fenti osztás eredményét!!
		movfw	divendLSB	; végül ezt kerekített/nem-kerekített osztási eredményt a W-be töltöm, aztán...
		addwf	akku2,w		; ...még ezt("mV@1.step") is hozzáadjuk--> így lesz Vmin-nél a redukált: Vmin; 255-nél a redukált: "redukRATE" !!
;............................
NOneedREDUCTION;.............
		movwi	INDF1++		; végül ezt a redukált/NEM-redukált "target_mV"-eredményt a RAM-ba letöltjük. Aztán FSR.1 is egyet lépik.
		decfsz	cntr2,f		; megvolt a 28 darab áttöltése?
		goto	loop_mV.transfer_toRAM	; még nem!
;::::::::::::::::::::::::::::::::::::::::
		clrw					; egy üres hely hagyása a 00BC cimen.	
		movwi	INDF1++
		movlw	LOW(forward_trim)
	MAKRO_101	eedatread_one
		movwi	INDF1++			; "forward_trim" a 00BD cimre kerül.
		movlw	LOW(reverse_trim)
	MAKRO_101	eedatread_one
		movwi	INDF1++			; "reverse_trim" a 00BE cimre kerül.
		movlw	LOW(kick_start_PWM)
	MAKRO_101	eedatread_one
		movwi	0[INDF1]		; "kick_start_PWM" a 00BF cimre kerül.
;__________________________________________________________________________________________________
;::::::::::::::::::::::::::::::::===>> aztán még a CUTOFF-LIMIT-et is módosítani(vagy nem) kell!!!!
	banksel	INDF		
		movlw	LOW(spd.ld_CTRLcutout)
	MAKRO_101	eedatread_one			; W-ben a CV10 ORIGINÁL értéke(000...255 lehet).
		btfss	NEEDtgt.mVreduction		; átugrás ha szükséges volt a REDUKCIÓ a RAM-ba töltés során--> akkor a CV10-et is redukálni kell!
		goto	NOneedREDUCTION_CV10	; ÁMDE: nincs redukció, így a CV10-et sem kell redukálni-->kihagyjuk az alábbiakat!
;----------------------------------------
		incf	WREG,w		; ideiglenesen eggyel növelve az alábbi vizsgálathoz:
		btfss	ZERO		; átugrás, ha CV10==255 volt.
		goto	CV10_not255	; CV10<>255--> redukálni kell.
;........................................
		movlw	.255
		goto	CV10_eq255	; mivel eredetileg sem volt CUTOFF-LIMIT, így a redukálás után se legyen CUTOFF-LIMIT!!
;----------------------------------------
CV10_not255
		decf	WREG,w		; CV10 eredeti értékének visszaállítása.
; a CV10 redukálását egyszerûsített módon számítjuk, némi pontatlanság árán:			REDUKÁLT_CV10 = (ORIGINÁL_CV10 * redukRATE) / 256																			
		movwf	multLSB			; multLSB= ORIGINÁL_CV10 --> ez lesz a szorzandó.
		movlw	LOW(reductionRATE_for_targetMVinRAM); --> a CV114-en van, értéke ITT: dec245.
	MAKRO_101	eedatread_one	; újra kiolvassuk W-be a kívánt redukciós arányt--> ez lesz a szorzó.						
	MAKRO_101	multiply_8x8	; ==> eredmény a [multMSB : multLSB]-ben keletkezik!
		movfw	multMSB			; az eredménynek csak az MSB-jét használjuk fel--> ezáltal megvalósítva a 256-tal történõ osztást!
		btfsc	multLSB,7		; FIGYELEM: a fenti szorzás eredménye maximum #FE01 lehet, vagyis "multMSB" = max #FE lehet!!
		incf	WREG,w			; de azért szükség esetén kerekítünk is.	"INCF" eredménye sosem lesz NULLA--> lásd a fenti sort.
;--------------------------------																		
NOneedREDUCTION_CV10;------------
CV10_eq255;----------------------
	banksel	DCC_bank
		movwf	target_mV_CUTOFF_limit	; végül ezt a redukált "CUTOFF_limit"-eredményt --vagy az eredeti CV10-et-- ide csak a RAM-ba letöltjük.
	banksel	INDF
;_______________________________________________________________________________________________________
;::::::::::::::::::::::::::::::::===>> és aztán még a CV2-CV5-CV6 feltöltése jön, redukálva/vagy nem!!!!
;
;;VVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVV--> alapvetõ sebességek kimásolása: CV2, CV5, CV6!!!!
		movlw	LOW(Vhigh)			; CV5-ön van, nem redukálva.
		btfsc	NEEDtgt.mVreduction	; átugrás ha NEM volt szükséges a REDUKCIÓ a RAM-ba töltés során.
		movlw	LOW(reductionRATE_for_targetMVinRAM);--> a CV114-en van, értéke ITT: dec245. Azonos a 28.seb-lépéshez tartozó REDUKÁLT.mV-értékkel!
	MAKRO_101	eedatread_one
		movwf	Vmax				; ide eltesszük csak a RAM-ba.
;::::::::::::::::::::::::::::::::::::					
		movlw	LOW(V_mid)			; CV6-on van, nem redukálva.
	MAKRO_101	eedatread_one		; beolvassuk W-be.
		btfss	NEEDtgt.mVreduction	; átugrás ha szükséges volt a REDUKCIÓ a RAM-ba töltés során--> akkor a CV6-ot is redukálni kell!
		goto	NOneedREDUCTION_CV6	; ÁMDE: CV6-ot sem kell redukálni-->kihagyjuk az alábbiakat!
;------------------------------------
; a CV6 redukálását is egyszerûsített módon számítjuk, némi pontatlanság árán:			REDUKÁLT_CV6 = (ORIGINÁL_CV6 * redukRATE) / 256
;																			
		movwf	multLSB			; multLSB= ORIGINÁL_CV6 --> ez lesz a szorzandó.
		movlw	LOW(reductionRATE_for_targetMVinRAM); --> a CV114-en van, értéke ITT: dec245.
	MAKRO_101	eedatread_one	; újra kiolvassuk W-be a kívánt redukciós arányt--> ez lesz a szorzó.						
	MAKRO_101	multiply_8x8	; ==> eredmény a [multMSB : multLSB]-ben keletkezik!
		movfw	multMSB			; az eredménynek csak az MSB-jét használjuk fel--> ezáltal megvalósítva a 256-tal történõ osztást!
		btfsc	multLSB,7		; FIGYELEM: a fenti szorzás eredménye maximum #FE01 lehet, vagyis "multMSB" = max #FE lehet!!
		incf	WREG,w			; de azért szükség esetén kerekítünk is.	"INCF" eredménye sosem lesz NULLA--> lásd a fenti sort.
;--------------------------------
NOneedREDUCTION_CV6;-------------
		movwf	Vmid			; ...és ide letesszük csak a RAM-ba.
;::::::::::::::::::::::::::::::::
		movlw	LOW(Vstart)		; CV2: redukáltunk vagy nem, ez az érték VÁLTOZATLAN marad!
	MAKRO_101	eedatread_one
		movwf	Vmin			; a RAM-ba letesszük.
		lsrf	WREG,w			; megfelezzük, és...
		movwf	Vmin_cor.ted	; ...ide eltesszük--> ez lesz a "speed_step"==0/"step_cntr.256"==0-nál érvényes korrigált-Vmin!!!!		
;
;vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv
;@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@====>>>>redukáltuk(vagy nem) és áttöltöttük a RAM-ba a "mV.256_tabla"-t az EEPROMból!!
;	és szükség esetén redukáltuk a CV10-et is, valamint a CV2(Vstart), CV5(Vhigh), CV6(Vmid) értékét is--> de mindet csak ide a RAM-ba! 
;
;
;::::::::::::::::::::::::::::::::::::::::==> a SEBESSÉG/TERHELÉS-SZABÁLYOZÁS állandóinak kitöltése jön alább!!!!
	banksel	INDF
		movlw	LOW(Kpff_PDFF)
	MAKRO_101	eedatread_one
		movwf	Kpdff
		movlw	LOW(Kp_PDFF)
	MAKRO_101	eedatread_one
		movwf	KP
		movlw	LOW(Ki_PDFF)
	MAKRO_101	eedatread_one
		movwf	KI
;....................................
;IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII
		movlw	LOW(INTx16_limit_EEPROM); EEPROMban az INTx16-határsebesség címe(CV116).
	MAKRO_101	eedatread_one		; a határértéket beolvassuk W-be(most pl ==06).
		btfss	ZERO				; átugrás, ha az INT-határ ==00-dik.
		goto	?.28i				; ha nem nulla, akkor még "INT-határ>=28"-vizsgálat is kell!
;....................................
		movwf	INTx16_limit		; ha az INT-határ ==00-dik, akkor dec.000 érték kerül bele VÉGLEGESEN az INTx16-limitbe.	
		goto	cont_with_PRO	; és folytatás a PRO-limittel.
;....................................
?.28i	sublw	.28-1				; W= lit-w= 27 - INThatár
		btfsc	CARY				; átugrás, ha az "INT-határ" >= dec28!
		goto	contINT			; ha 1...27. között van az INT-határ, akkor OK az ideiglenes INTx16-limit!!
;....................................
		movlw	.255				; ha az INT-határ ==28. vagy nagyobb, akkor a dec.255 érték kerül bele az INTx16-limitbe, mert ekkor...
		movwf	INTx16_limit		; ...úgyis a teljes sebesség-tartományban 16-szoros INT-hatás szükséges(akár van redukció, akár nincs)!										
		goto	cont_with_PRO	; és folytatás a PRO-limittel.
contINT;.............................		
		sublw	.28-1				; W= lit-w= lit-(lit-w)= 27 - (27-w)= w	--> visszaáll az eredeti(CV116-ból lehozott) érték!!	Azután... 
		addlw	LOW(mV.256_tabla_inRAM)	; ...hozzáadjuk az elõbb redukáltan RAM-ba töltött "target_mV"-táblázat kezdõcímét($00A0==$2050), és...
		decf	WREG,w					; ...eggyel csökkentés után-->  W most például a 6.speed-hez tartozó REDUKÁLT "target_mV"-ra mutat,...
		movwf	FSR1L				; ...végül ide betöltjük (a tábla-HIGH-cím már elõzõleg beállítva lett).
		moviw	INDF1++				; most behozzuk az ehhez a sebesség-lépéshez tartozó REDUKÁLT "target_mV" értéket,...
		movwf	INTx16_limit		; ...majd ide ideiglenesen eltesszük. Ezután beolvassuk az eggyel magasabb sebesség-lépéshez...
		moviw	0[INDF1]			; ...(most pl 7.-hez) tartozó "target_mV" értéket(mert az elõbb az FSR1 eggyel továbblépett).
		addwf	INTx16_limit,f		; ezt hozzáadva az eltett elõzõhöz(túlcsordulásnál a CARY==1 lett!!), majd a CARY-vel együtt...
		rrf		INTx16_limit,f	; ...kettõvel osztva---> ilymódon "INTx16_limit"= (6.seb-mV + 7.seb-mV) /2---> a kettõ közé áll be(most pl=.17)!
;....................................
cont_with_PRO;PPPPPPPPPPPPPPPPPPPPPPP
		movlw	LOW(PROx16_limit_EEPROM); EEPROMban a PROx16-határsebesség címe(CV117).
	MAKRO_101	eedatread_one		; a határértéket beolvassuk W-be(most pl ==28-dik).
		btfss	ZERO				; átugrás, ha a PRO-határ ==00-dik.
		goto	?.28p				; ha nem nulla, akkor még "PRO-határ>=28"-vizsgálat is kell!
;....................................
		movwf	PROx16_limit		; ha a PRO-határ ==00-dik, akkor dec.000 érték kerül bele VÉGLEGESEN a PROx16-limitbe.	
		goto	cont_I.P.		; és folytatás OTT.
;....................................
?.28p	sublw	.28-1				; W= lit-w= 27 - PROhatár
		btfsc	CARY				; átugrás, ha a "PRO-határ" >= dec28!		
		goto	contPRO			; ha 1...27. között van a PRO-határ, akkor OK az ideiglenes PROx16-limit!!
;....................................
		movlw	.255				; ha a PRO-határ ==28. vagy nagyobb, akkor a dec.255 érték kerül bele a PROx16-limitbe, mert ekkor...
		movwf	PROx16_limit		; ...úgyis a teljes sebesség-tartományban 16-szoros PRO-hatás szükséges(akár van redukció, akár nincs)!
		goto	cont_I.P.		; és folytatás OTT.
contPRO;.............................
		sublw	.28-1				; W= lit-w= lit-(lit-w)= 27 - (27-w)= w	--> visszaáll az eredeti(CV117-bõl lehozott) érték!!	Azután... 
		addlw	LOW(mV.256_tabla_inRAM)	; ...hozzáadjuk az elõbb redukáltan RAM-ba töltött "target_mV"-táblázat kezdõcímét($00A0==$2050), és...
		decf	WREG,w					; ...eggyel csökkentés után-->  W (most) például a 4.speed-hez tartozó REDUKÁLT "target_mV"-ra mutat,...
		movwf	FSR1L				; ...végül ide betöltjük( a tábla-HIGH-cím már elõzõleg beállítva lett).
		moviw	INDF1++				; most behozzuk az ehhez a sebesség-lépéshez tartozó REDUKÁLT "target_mV" értéket,...
		movwf	PROx16_limit		; ...majd ide ideiglenesen eltesszük. Ezután beolvassuk az eggyel magasabb sebesség-lépéshez...
		moviw	0[INDF1]			; ...([most] pl 5.-hez) tartozó "target_mV" értéket(mert az elõbb az FSR1 eggyel továbblépett).
		addwf	PROx16_limit,f		; ezt hozzáadva az eltett elõzõhöz(túlcsordulásnál a CARY==1 lett!!), majd a CARY-vel együtt...
		rrf		PROx16_limit,f	; ...kettõvel osztva---> ilymódon "PROx16_limit"= (4.seb-mV + 5.seb-mV) /2---> a kettõ közé áll be([most] pl=.13)!
;....................................
cont_I.P.; IPIPIPIPIPIPIPIPIPIPIPIPIP
		nop
;		
;................................
;££££££££££££££££££££££££££££££££---->>>>áttöltjük --az aktuális "lamps_dimmer"-hez igazítva-- a "FADEin_forLED"-táblát a FLASHPROM-ból a RAM-ba!
	banksel	INDF
		movlw	HIGH(SLOW_FADE_pwm_tabla_forLED)	; innen töltünk(most:$0F00-tól)...
		movwf	FSR1H
		movlw	LOW(SLOW_FADE_pwm_tabla_forLED)
		movwf	FSR1L
		movlw	HIGH(FADEi.o_pwm_tabla_inRAM)		; ...ide: a $0120==20A0 cimtõl kezdõdõen(2.bank!) a $015F-ig.
		movwf	FSR0H
		movlw	LOW(FADEi.o_pwm_tabla_inRAM)
		movwf	FSR0L
		movlw	LOW(lamps_dimmer)	; ezt a jelenleg érvényes fényerõt...
	MAKRO_101	eedatread_one		; ...behozzuk a CV113-ból, és...
		movwf	akku2				; ...ide eltesszük.
		movlw	d'64'
		movwf	cntr2				; 64db bájtot kell áthelyezni.
loop_FADE.transfer_toRAM;............
		moviw	INDF1++
		movwf	multLSB				; az eredeti táblabeli érték a szorzandó,...
		movfw	akku2				; ...ez pedig a szorzó.
	MAKRO_101	multiply_8x8
		movfw	multMSB				; W-ben most: [(eredeti táblaérték) * (lamps_dimmer)] / 256
		btfsc	multLSB,7			; FIGYELEM: a fenti szorzás eredménye maximum #FE01 lehet, vagyis "multMSB" = max #FE lehet!!	
		incf	WREG,w				; szükség esetén kerekítünk!	"INCF" eredménye sosem lesz NULLA--> lásd a fenti sort.
		movwi	INDF0++				; és ezzel áttettük a RAM-ba.
		decfsz	cntr2,f				; átugrás, ha mind a 64 bájtot áttöltöttük.
		goto	loop_FADE.transfer_toRAM; de még nem!
;------------------------------------
;££££££££££££££££££££££££££££££££--->>>áttöltöttük --az aktuális "lamps_dimmer"-hez igazitva-- a "FADEin_forLED"-táblát a FLASHPROM-ból a RAM-ba!
;
;
;::::::::::::::::::::::::::::::::==>következõkben a gyorsulási/lassulási paramétereket kitöltjük a RAM-ba!!!!
	banksel	INDF
		movlw	LOW(Accele)		; CV3
	MAKRO_101	eedatread_one
		movwf	cv3.23_inRAM
		movlw	LOW(Accel_adj)	; CV23
	MAKRO_101	eedatread_one
		btfss	WREG,7			; 7.bit(elõjel-bit) = 0/1 ?
		goto	$+3				; elugrás, ha pozitiv(==0) az elõjel--->hozzáadás kell.
		bcf		WREG,7			; negativ(==1) elõjel esetén elõször töröljük az elõjel-bitet, majd...
		sublw	00				; ...minuszba foditjuk a W-t--->kivonás kell.
		addwf	cv3.23_inRAM,f	; "cv3.23_inRAM"---> CV3 +/- (CV23)
		movlw	LOW(Decele)		; CV4
	MAKRO_101	eedatread_one
		movwf	cv4.24_inRAM
		movlw	LOW(Decel_adj)	; CV24
	MAKRO_101	eedatread_one
		btfss	WREG,7			; 7.bit(elõjel-bit) = 0/1 ?
		goto	$+3				; elugrás, ha pozitiv(==0) az elõjel--->hozzáadás kell.
		bcf		WREG,7			; negativ(==1) elõjel esetén elõször töröljük az elõjel-bitet, majd...
		sublw	00				; ...minuszba foditjuk a W-t--->kivonás kell.
		addwf	cv4.24_inRAM,f	; "cv4.24_inRAM"---> CV4 + (elõjeles-CV24)
;
;::::::::::::::::::::::::::::::::::::::::==> DEKÓDER-CIM/ÁLLAPOT jelzõinek kitöltése lesz itt alább!!!!
	banksel	INDF
		clrf	Decoder_adrHI	; elõzetesen
		clrf	Operative_adrHI	; elõzetesen
		movlw	LOW(DEC_adr)	; a CV1-ben lévõ VALÓDI LOCO-cim!
	MAKRO_101	eedatread_one	; W-ben a CV1 értéke--> az 1-bájtos VALÓDI DEKÓDER-cim!
		btfss	addr_CV1.adv	; átugrunk, ha 2-bájtos cimzés engedélyezett(a CV29 5.bitjén!)	
		goto	not_advanced_addr	; 1-bájtos cimzés esetén a CV1-et tesszük le oda.
		movlw	LOW(ADV_adr)
	MAKRO_101	eedatread_one	; W-ben a CV17 értéke--> a 2-bájtos cim MSB-je (közben EEADR eggyel tovább lépett)
		movwf	Decoder_adrHI	; ide kell, mert EZT a CONSIST-cim NEM irja át!!
		movwf	Operative_adrHI	
	MAKRO_101	eedatread_many	; W-ben a CV18 értéke--> a 2-bájtos cim LSB-je
not_advanced_addr;...............
		movwf	Decoder_adrLO	; ide kell, mert EZT a CONSIST-cim NEM irja át!!
		movwf	Operative_adrLO
;................................
		bcf		consist_active	; elõzetesen: CONSIST-mód--> inactiv
		bcf		consist_dir		; elõzetesen: CONSIST-iránya--> normál
		movlw	LOW(CONSISTadr)
	MAKRO_101	eedatread_one	; W-ben a CV19 értéke--> a CONSIST DIRECTION/ADDRESS
		btfsc	WREG,7
		bsf		consist_dir		; CONSIST-irány== REVERSE jelzése.
		andlw	b'01111111'		; a tényleges CONSIST-cim kimaszkolása
		btfsc	ZERO			; átugrás, ha létezik(vagyis: NEM NULLA) a cim.
		return				; ha a cim== nulla, akkor a CONSIST-mód inaktiv!
;................................
		movwf	Operative_adrLO	; ha nem nulla a cim, akkor aktiv a CONSIST-mód, igy letesszük ezt a cimet az AKTIV_LO-CIM-re!...
		clrf	Operative_adrHI	; ...ezt pedig nullázzuk...
		bsf		consist_active	; ...és jelezzük hogy a CONSIST-mód most aktiv.
		return 			; ez eltart 60usec-ig!!	
;
;-----------------------------------------------------------------------
;---------------------- REFRESH-RAM vége -------------------------------
;=======================================================================
;
;%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
;-CONFIG-VARI ---- a CONFIG-VARIABLEk 1.lapi rutinjának ez a vége ---- CONFIG-VARI CONFIG-VARI 
;÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷÷
;			
;
;
;
;RRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRR
total_inic
	banksel	INDF;.......... 0. bank inic
		clrf	PORTA		; biztonság kedvéért mindent nullázok.
		bsf		MOTORpwmPIN	; a motor-hajtó PWM(RA4==P1B) aktiv-LO szintû, ezért ide Hi kell!! 
							; DE: ez induláskor még bemenet, igy az R5=4k7 a +5V-ra felhúzza!!
		bsf		LOCOdirPIN	; ezt pedig ELÕRE-irányra állítjuk.
		bsf		RHTlampsPIN	; a JOBB-LÁMPA-fényerõ láb(RA0) aktiv-LO szintû, ezért ide Hi kell!!
		bsf		LFTlampsPIN	; a BAL-LÁMPA-fényerõ láb(RA1) is aktiv-LO szintû, ezért ide Hi kell!!
	banksel	LATA;.......... 2.bank közbeszúrás:
		clrf	LATA		; biztonság kedvéért mindent nullázok.
		bsf		MOTORpwmPIN	; a motor-hajtó PWM(RA4==P1B) aktiv-LO szintû, ezért ide Hi kell!!
		bsf		LOCOdirPIN	; ezt pedig ELÕRE-irányra állítjuk.
		bsf		RHTlampsPIN	; a JOBB-LÁMPA-fényerõ láb(RA0) aktiv-LO szintû, ezért ide Hi kell!!
		bsf		LFTlampsPIN	; a BAL-LÁMPA-fényerõ láb(RA1) is aktiv-LO szintû, ezért ide Hi kell!!
	banksel	CCP1CON;....... 5.bank közbeszúrás:
		clrf	CCPR1L		; biztonság kedvéért a motor-PWM-et is nullázom!
		clrf	CCP1CON		; PWM-LSbitek=00, Capture/Compare/PWM disabled!
	banksel	APFCON0;........2.bank közbeszúrás:
		movlw b'00101011'	; 7.bit='0'-->Rx on RA1, 6.bit='0'-->SDO on RA0, 5.bit='1'-->SS1 on RA0, 4.bit='0'-->none,...
		movwf	APFCON0		; ...3.bit='1'-->T1G on RA3, 2.bit='0'-->Tx on RA0, 1.bit='1'-->P1B on RA4(ez a lényeg!), 0.bit='1'-->P1A on RA5.
;		
	banksel TRISA;......... 1.bank inic
		movlw	00ff
		movwf	TRISA		; most még mindet bemenetre (reset után úgyis ez van).
		bcf		MOTORpwmPIN	; RA4/LATA4==P1B azonnal kimenetté válik a PWM-meghajtáshoz, most még biztonságból HI-szintre!!
		bcf		LOCOdirPIN	; RA5 is kimenet lesz, hogy az ELÕRE-irány érvényesüljön!!
		bcf		RHTlampsPIN	; RA0/LATA0 AZONNAL kimenetté válik a JOBB-LÁMPÁKhoz, mégpedig HI-szinten!
		bcf		LFTlampsPIN	; RA1/LATA1 is AZONNAL kimenetté válik a BAL-LÁMPÁKhoz, mégpedig HI-szinten!
	banksel	ANSELA;........ 3.bank közbeszúrás:
		movlw	b'00000100'	; RA5=digitál-kimenet a FWD/BWD vezérléshez, RA4==P1B=PWM-kimenet a motorhoz, RA3=csak digital-in lehet for DCC-in,...
		movwf	ANSELA		; ...RA2==AN2=analóg-in for BEMF, RA1=digital-kimenet a BAL-lámpákhoz by SOFT-PWM,...
;							; ...RA0=digital-kimenet a JOBB-lámpákhoz by SOFT-PWM.
	banksel TRISA;......... 1.bank inic folytatása
		clrf	PIE1
		clrf	PIE2
		movlw   b'00011000'	; 7.bit=0-->WPU egyenként enab/disab, 6.bit=0-->EXT-INT falling edge, 5.bit=0-->TMR0 from intosc/4,			
		movwf   OPTION_REG	; 4.bit=1-->incr Hi->Lo at T0CKI-pin, 3.bit=1-->prescaler NOT assigned to TMR0(nincs osztás), 2/1/0.bit=000-->presc=1:2.			
		movlw   0f
		movwf   PCON		; stack over/underflow nincs jelezve, MRCL-POR-BOR-RESET nem történt.
		movlw   b'01111010'	; "0"-->4*PLL disabled, "1111"-->16 MHz HF-oszci, "0"-->semmi, "10"-->sys-clk=int-osc.
		movwf   OSCCON
		clrf	OSCTUNE
;
	ifdef	PROGRAMMER
		btfss	OSCSTAT,HFIOFR	; átugrás, ha már készen áll a belsõ HF-oszcillátor.
		goto	$-1
		btfss	OSCSTAT,HFIOFL	; átugrás, ha már 2%-os pontosságúra beállt a belsõ HF-oszcillátor.
		goto	$-1
		btfss	OSCSTAT,HFIOFS	; átugrás, ha már 0,5%-os pontosságúra beállt a belsõ HF-oszcillátor.
		goto	$-1
;		btfss	OSCSTAT,PLLR	; átugrás, ha a 4*PLL-áramkör is mûködõképessé vált!	ITT: PLL kikapcsolva van!!!!	
;		goto	$-1
	endif
;
		movlw	b'00001000'	; "0"=none, "00010"=AN2(RA2) van most csatlakoztatva, "0"=átalakitás STOP, "0"=ADC most még disabled!
		movwf	ADCON0
		movlw	b'00100011'	; "0"=left justified, "010"=Fosc/32-->2usec, "00"=none, "11"=Vref-plus==>FVR-1-rõl(4096mV)!
		movwf	ADCON1
		movlw	b'00010100' ; "00"=xx, "01010"=1/32768 osztás: ~1sec, 0.bit(SWDTEN-bit)=="0"---> watchdog-timer most DISABLED by szoftver!
		movwf	WDTCON
;	
	banksel INDF;.......... 0.bank inic
		bcf   	INTCON,GIE	; MINDEN megszakitás disabled.
		btfsc 	INTCON,GIE	; mert a BCF alatt is jöhet megszakitás, és annak vége 1-re teszi a GIE-t!
		goto  	$-2
;----->>>>>>>;clrf	PCLATH		; ezt talán MÉGSE ÁLLITSUK EL!!!
		clrf	PIR1
		clrf	PIR2
		clrf	TMR0		
		movlw	b'00010000'	; '00'=TMR1 source=Fosc/4, '01'=1:2 prescaler a 20msec-hoz, '0'=LPosc disab,...
		movwf	T1CON		; ...'0'=EXclk syncron to Fosc, '0'=semmi, '0'=TMR-1 STOP még.
		movlw	b'00000000'	; TMR1 gate disab, gate Lo-aktiv, gate toggle & single-pulse disab, acquisition kész, gate-sign from PIN.
		movwf	T1GCON
		clrf	TMR1L
		clrf	TMR1H			
		movlw	b'00000000'	; "0"=semmi, "0000"=TMR2 postscaler 1:1, "0"=timer2 STOP most még, "00"=prescaler=1:1
		movwf	T2CON		; ezáltal 16MHz-es oszcillátor esetén a PWM-periódus frekvenciája---> 15625 Hz lesz, ha PR2=#FF!!
		clrf	TMR2
		movlw	00ff
		movwf	PR2
		clrf	CPSCON0		; kapacitiv szenzing modul disabled & 0. csatorna lenne
		clrf	CPSCON1
;
	banksel	LATA;.......... 2.bank inic
;		clrf	LATA		; már elõzõleg beállítva.		
		movlw	b'00000010'	; 7.bit=0-->comparator disab, 6.bit=0-->readable, 5.bit=0-->OUT not present on PIN, 4.bit=0-->NOT INVERTED,... 
		movwf	CM1CON0		; ...3.bit=0-->nothing, 2.bit=0-->lowPOWER+lowSPEED, 1.bit=1-->hiszterézis enab, 0.bit=0-->aszinkron to TMR1.
;	
		movlw	b'00100000'	; 7.bit=0-->INTdisab at rising, 6.bit=0-->INTdisab at falling, 5./4.bit=10-->C1VP connect to FVR2,... 
		movwf	CM1CON1		; ...3./2./1.bit=000-->nothing, 0.bit=0-->C1VN connect to [C12in0-](AN1==RA1==6.láb).	
		clrf	CMOUT		; úgyis csak olvasható a kimeneti 1db bit.
		movlw	b'11000011'	; 7.bit=1-->FVR-1/2 enabled, 6.bit=1-->only read, 5.bit=0-->temperature disabled, 4.bit=0-->temperature LOrange,...
		movwf	FVRCON		; ...3./2.bit="00"-->FVR-2 for COMP+/(DAC-REF)==OFF, 1./0.bit="11"-->FVR-1 for ADC-REF==4096 mV!! 		
		movlw	b'00001000'	; 7.bit=1-->DAC disabled, 6.bit=0-->lowPOWER to Vss, 5.bit=0-->DACOUT not present on PIN, 4.bit=0-->nothing,...
		movwf	DACCON0		; ...3./2.bit=10-->{DAC+} come from FVR-2, 1./0.bit=00-->nothing.
		clrf	DACCON1		; DAC output feszej most=0.
;
		bsf		BORCON,SBOREN	; szoftverileg is engedélyezem a BOR-t!
	ifdef	PROGRAMMER		
		btfss	BORCON,BORRDY	; átugrás, ha a BOR-áramkör mûködésre készen áll.
		goto	$-1
	endif
;
		clrf	SRCON0		; SR-LÁCS disab, CLK-ütemezés, egyéb disabledek.
		clrf	SRCON1		; egyéb LÁCS-vezérlés beállitások.
;
;		movlw b'00101011'	; ez már elõzõleg(beszúrásként) be lett állítva!!!!
;		movwf	APFCON0		
;	
	banksel	ANSELA;........ 3.bank inic
;		movlw	b'00000100'	; ez már elõzõleg(beszúrásként) be lett állítva!!!!
;		movwf	ANSELA	.
;
		clrf	RCSTA		; receiver-status: serial disabled, NO frame/overrun error. 
		movlw	b'00000010'	; transmit-status: transmit disabled, TSR empty.
		movwf	TXSTA
		movlw	b'01000000'	; receiver is IDLE.
		movwf	BAUDCON	
;
		bcf		EECON1,WREN		; biztonság kedvéért!!!!
;	
	banksel	WPUA;.......... 4.bank inic
		clrf	WPUA		; összes A-porton WEAK-PULL-UP disabled,...	
		bsf		WPUA,WPUA4	; ...kivéve a digitális kimenet RA4-et, ahol felhúzó kell INDULÁSKOR(csakhogy már rég kimenet)!			
;		
		clrf	SSP1BUF           
		clrf	SSP1ADD
		movlw	00ff          
		movwf	SSP1MSK
		movlw	b'00000000'	; 7.bit=0-->SMP at middle, 6.bit=0-->CKE transmit from idle to active, 5.4.3.2.1.bitek for I2C, 0.bit=0-->BF üres.         
		movwf	SSP1STAT
		movlw	b'00010001'	; 7.bit=0-->WCOL, 6.bit=0-->SSPOV, 5.bit=0-->SSPEN: SSP disabled, 4.bit=1-->CKP: clock-idle is Hi,...
		movwf	SSP1CON1  	; 3.2.1.0.bitek=0001--> SSP is in MASTER mode with Fosc/16==1 usec clock idõvel ==>1 bájt átvitele 8usec-ig tart.	        		                          
		clrf	SSP1CON2 	; csak for I2C.         
		movlw	b'00000000'	; 7.6.5.bitek for I2C, 4.bit=0-->MASTER-módban hatástalan, 3.2.1.0.bitek for I2C.          
		movwf	SSPCON3
;
	banksel	CCP1CON;....... 5.bank inic	
		clrf	CCP1CON		; capture/compare/PWM-1 --> OFF, LSBbitek==00.
		clrf	CCPR1L		; a kezdeti PWM-1(MSB)==0.
		clrf	CCP1AS		; auto-shutdown disabled.	
		clrf	PWM1CON		; CSAK HALF-BRIDGE módhoz kellenek: auto-restart-after-shutdown disabled, no delay.
;
		movlw	b'00010000'						
		movwf	PSTR1CON	; ha majd alább az 1.bit=1 lesz, akkor megjelenik az RA4/RA0-lábon a P1B PWM-jel (szélességét a CCPR1L állitja).
							; ha a 0.bit=1 lenne akkor megjelenne az RA5/RA2-lábon a P1A PWM-jel (szélességét szintén a CCPR1L állitja).
							; mindez úgy igaz, ha SZIMPLE-PWM-módra vannak állitva(CCP1CON <7:6>==00)!!!! 
;		movlw	b'01010100'	; PWM-4 és PWM-3 by TMR4(for CCP4 és CCP3), PWM-2 szintén by TMR4(for P2A), PWM-1 by TMR2(for full-bridge PWM) 
;		movwf	CCPTMRS		; ez rendeli hozzá az egyes PWM-ekhez a megfelelõ TIMEReket! (De a szimulátorban minden PWM csak a TMR2-vel ment)
; Tulajdonképpen csak ennek az MPLAB-nak(v8.92)a szimulátorában nem teszi!===> A kész hardverben már szépen ment a motor-pwm 15625 Hz-el,...
; ...a világitás PWM-je pedig a felprogramozás szerinti 3906 Hz-el!!  És pl. az F4 PWM-je pedig az elõirt 976 Hz-el!! SZÓVAL MINDEN O.K.!!!!
;===========================> FENTIEK VISZONT EBBEN A PIC-ben NEM LÉTEZNEK!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
;
;	banksel	CCP3CON;....... 6.bank inic
; 
;==>>ez a bank ebben a PIC-ben ÜRES!!!!
;
	banksel	IOCAF;......... 7.bank inic			
		clrf	IOCAP		; semmiféle IO-change nincs engedélyezve.
		clrf	IOCAN
		clrf	IOCAF
		movlw	b'00100111'	; 0=disab, 0=pin disab, 1=slew-rate enab, 00=0% duty, 111=1:128.
		movwf	CLKRCON		; "referencia clock control" regiszter.
;		
;	banksel	T4CON;......... 8.bank inic
; 
;==>>ez a bank ebben a PIC-ben ÜRES!!!!
;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;RAM-törlés (0. és 1. bankot csak).....................
	banksel INDF	
		movlw   20
		movwf   FSR0L
		clrf	FSR0H
		bcf		FSR0L,7		; elõször $20-ra mutat,...
		clrf    INDF0
		bsf		FSR0L,7		; ...most pedig elõször $A0-ra mutat.
		clrf	INDF0
		incf    FSR0L,f		; egyet lépik $A1-re illetve $21-re.
		btfss   ZERO
		goto    $-6
;
;------------------------------------------------------
;PWM-1(full-bridge)--inic....--> PWM-lábak most még bemenetre vannak állitva, és a kimeneti lács Lo szintû! MOTOR-HAJTÁShoz!!!!
	banksel	INDF
		movlw	00ff		; PR2 értéke a motor 15625 Hz-jéhez. CCP1CON 5. és 4. bitje==00.					
		movwf	PR2
	banksel	CCP1CON
		movlw	b'00001111'	; bit<7:6>=00-->single-mód, bit<5:4>=00-->LSB PWMduty-bitek, bit<3:2>=11-->PWM-módban van,...
		movwf	CCP1CON		; bit<1:0>=11-->P1B (és P1A is ha üzemel) aktiv-Lo--> mert a P1B közvetlenül vezérli a meghajtó Q5 SOURCE-jait!!!! 
;							
		clrf	CCPR1L		; a kezdeti PWM==0(a portláb most HI-szinten van az aktív-LO miatt), hogy el ne induljon a motor!!
		bsf		PSTR1CON,STR1B	; no ettõl jön ki igazán a PWM-jel a P1B lábon!!!!!!!!
	banksel	INDF		
		movlw	b'00000000'	; postscaler=1:1(nem használt); TMR2 leállitva; TMR2 prescaler==1:1 ==> 15625 Hz-hez!						
		movwf	T2CON
		bsf		T2CON,TMR2ON; TMR2 inditása.
		bcf		PIR1,TMR2IF	; TMR2 túlcsordulás-jelzés törlése.
		btfss	PIR1,TMR2IF	
		goto	$-1			; várok az elsõ túlcsordulásra(== nullázódásra), mert ilyenkor kell indulni egy újabb PWM-ciklusnak!
;
	banksel	TRISA
		movlw	b'00001100'	; RA5 kimenet a FWD/BWD-irányhoz--> már rég kimenetre állitva, 
		movwf	TRISA		; RA4==P1B kimenet for motor-PWM--> már rég kimenetre állitva,  
		nop					; RA3(Vpp) digital bemenet for DCC-IN, RA2==AN2 pedig analóg-bemenet a motorfeszej méréséhez,  
		nop					; RA1 kimenet a BAL-LÁMPÁKhoz--> már rég kimenetre állitva, RA0 kimenet a JOBB-LÁMPÁKhoz--> már rég kimenetre állitva.
;
;------------------------------------------------------
;------------------------------------------------------
		nop
	banksel	INDF
		bsf		actual_dir	; ELÕRE-IRÁNY jelzése.
;::::::::::::::::::::::::::::
		nop	
		call	refresh_RAM	; bizonyos RAM-regiszterek feltöltése a DATA_EEPROM-ból!(pl:CV29,CV49,DEKÓDER-CIM,BEMF-állandók,stb.)
		nop
;::::::::::::::::::::::::::::				
	ifdef	PROGRAMMER
	banksel	ADCON0
		bsf		ADCON0,ADON	; enable ADC-modul. Ekkor már az AN2(00010) csatorna van választva, és a BALra(ADRESH-ba)-rendezés érvényes!! 
	endif
;...............................................
;other-inic.....................................
	banksel	INDF
		bcf   	INTCON,GIE	; MINDEN megszakitás disabled.
		btfsc 	INTCON,GIE	;mert a BCF alatt is jöhet megszakitás, és annak vége 1-re teszi a GIE-t!
		goto  	$-2
;
	banksel	DCC_bank		; 1.bank
		clrf	addr_MSB_rx	; ez tutira nulla legyen.
		movlw	00ff
		movwf	addr_rx		; alapból feltöltjük egy teljesen értelmetlen parancssal, hogy az összehasonlitásnál nem-azonos legyen,...
		movwf	cmd1_rx		; ...és ezáltal az elsõ beérkezõ valódi DCC-parancsot MINDENKÉPPEN végrehajtsa!
		clrf	cmd2_rx		; Akár RESET, akár IDLE, akár BÁRMI MÁS is az a parancs!				
		movlw	03
		movwf	cmd_qty_rx
	MAKRO_101	identity_check_and_refill	; "_OLD"-ok és 0.banki vétel-bájtok($60...) feltöltése az ÉRTELMETLEN-nel!
;................................
	banksel	INDF
		movf	Decoder_adrLO,f	; a dekóder tényleges(==CV1-es) cime...
		btfsc	ZERO			; ...vajjon nulla?? Átugrás, ha nem nulla.
		goto	ANALOG_mode		; ám ha CV1==00, akkor ez azt jelenti, hogy a dekóder ANALÓG-módusban van/lehet!! Ez bizony NMRA-szabványos!!!!
;................................
		btfss	STATUS,NOT_TO	; vajjon történt-e WDT-reset?---> azaz WDT-resetbõl jutottunk ide? Átugrás, ha nem.
		goto	ANALOG_mode		; WDT-RESET történt: vagyis valószinûleg nem érkezett érvényes DCC-paket a timeout-idõ alatt!!
		goto	DIGITAL_mode	; nem történt WDT-reset.
;::::::::::::::::::::::::::::::::
ANALOG_mode;:::::::::::::::::::::
		clrwdt
		btfss	altPWRsource	; "alternate-power-source" egyáltalán engedélyezett(CV29/2.bitje)? Átugrás, ha igen.
		goto	DIGITAL_mode	; NEM engedélyezett!
;................................
	banksel	DCC_bank
		bsf		analog_DCmode	; "egyenáramú-analóg módban vagyunk"-jelzése a "flags_forDCC.ADC.PWR" regiszter 1.bitjén!
	banksel	INDF
		nop
		nop		; ide további ANALÓG-beállitások jöhetnének, majd akár kihagyhatók a "DIGITAL_mode" beállitásai is!!!!!!!!
		nop
;
;::::::::::::::::::::::::::::::::::::
DIGITAL_mode;::::::::::::::::::::::::	 		
	banksel	DCC_bank	
		clrf	packet_status		; "packet_status"== 00----> "packet_start"-tal indulunk!!!
		movlw	b'10000000'			; lehetne a 7.bit(RX_bit)==0 is! Byte not ready, prev-level=0, not in SYncron, stb.!
		movwf	pkt.bit_RX_status
		movlw	b'00000000'
		movwf	flags_forDCC.ADC.PWR; packet not ready, nem-azonos parancs, BEMF-mérés lehet, POWER-módok, stb.!
;						
		clrf	main_cntr.4msec			; gyorsitás-lassitás/sebesség.terhelés-szabályozás/effektek idõzités-számlálója.
		clrf	BEMF_meas_period_cntr	; motor-leállitás és BEMF-mérés idõzités-számlálója.
		clrf	sec_BEMF_period_cntr	; segédszámláló az elõzõhöz.
		bsf		sec_BEMF_period_cntr,2	; a "sec_BEMF_period_cntr" igy veszi fel az alapértékét==04!
;
		clrf	target_mV.1
	banksel	INDF
		clrf	other_flags		; fails, cv6Byt, cvsame, pos.negFLAG, SlowFade_set@autDIT, autoDITCH_isACTIVE, NEEDtgt.mVreduction, alapértékre.
		bcf		fails			; kezdetben hibamentesen indulunk!
		clrf	decoderSTAT		; "serviceMODE", "consist_active", "consist_dir", "cmd_forConsist_addr", "dir_changed" nullázva induláskor!
		bsf		actual_dir		; kezdetben az irány: elõre!
		clrf	new_speed
		clrf	new_speed.256
		clrf	new_speed.256_@dirchg
		clrf	step_cntr.256
		clrf	acce.dece_timer
		incf	acce.dece_timer,f; kezdetnél ==01 legyen benne, azonosan az "elérte-a-célértéket" esettel!!		
		clrf	target_mV
		clrf	result_PWM
		clrf	INTEGforPDFF
;
		clrf	XXX.SHT.Edir.E_BITs		; induláskor: minden kikapcsolva-->XXX-on/off, SHUTLE-on/off, ENG-dir: fwd, Engring ctrl-on/off)!
		clrf	actual_accel.decel_rate		; talán ezt nem lenne szükséges nullázni for MOZDONYVEZETÕ-MÓD...
		incf	actual_accel.decel_rate,f	; ...ezért inkább ==1 értéket adunk nekije.	
		clrf	SH_flags				; induláskor nullázzuk: "SHUTTLE_on.off_byF6","SHUTTLE_in_progres?","ENGmode_on.off_byF8",stb. jelzõket!			
;		
		movlw	06	
		movwf	SVCmode_timer
		clrf	pktTO_timer	
;
		movfw	TMR0
		movwf	random			; az RND-kezdõérték. De nem igazán véletlen, mert a bekap óta mindig azonos idõ telt el!!
		nop						; Valódi véletlen-kezdõértéket majd az elsõ beérkezõ FUNCTION-ONE-parancs után fog kapni!!!!!
		bcf		real_RND_number	; ezzel jelezzük is, hogy még nem igazán véletlen a kezdõérték!		
;
		nop
		nop			; --->idelehetnekmég
		nop	
;	
;................................................	
	banksel	INDF			
		movlw	b'01100000'	; NULLA sebesség és ELÕRE irány...
		movwf 	spd.dir_cmd		; átalakitjuk az újonnan érkezõvel összehasonlitás céljára:
		swapf	spd.dir_cmd,w	; most ilyen lesz a W-ben:          s4-s3-s2-s1---0-1-dir-s0
		lsrf	WREG,w			; most meg ilyen a W-ben:            x-s4-s3-s2---s1-0-1-dir  és:  s0-->C
		rlf		spd.dir_cmd,f	; végsõ alakja pedig a CMD1-ben:    1-dir-s0-s4---s3-s2-s1-s0 <--C-bõl bement az s0
;
		movlw	b'10000000'		; lámpák és F1...F4 kikapcsolva...
		movwf	FL.FX_cmd		; átalakitjuk az újonnan érkezõvel összehasonlitás céljára:
		lslf    FL.FX_cmd,f
		lslf    FL.FX_cmd,f		; ezáltal az 1:0 bitek =="00" lesznek---> lámpák kioltva. Alakja: 0-FL-F4-F3---F2-F1-Lrr-Lfw
								; az összes lámpa kioltott állapotát jelezzük is az alábbiakkal:
		clrf	lampsSTAT		; induláskor nullázzuk: "MAIN_ON.OFFbyDCC","GYRA_pointer_dirRHT/LFT","SlowFadeON/OFF_active",stb. jelzõket!
		clrf	changed_FL.FX	; valamint még ezt is nullázzuk.
		clrf	SlowFade_cntr	; számlálója is nullázva.
	banksel	DCC_bank
		clrf	RHTlumin_ACTUAL	; a tényleges SOFT-PWM-fényerõk is nullák induláskor.
		clrf	LFTlumin_ACTUAL
		clrf	lumin_cntr
	banksel	INDF
;
		movlw	b'00000000'
		movwf	F5_F12_cmd	; mind kikap, alakja: F12-F11-F10-F9(effektek!)---F8-F7-F6-F5(ENGring: off, ENG-dir: fwd, SHUTTLE: off, XXX)
;
	banksel	motorPWMbank
		clrf	motorPWMduty; biztos ami biztos=> zéró PWM-1 -ráta a motorhoz!
	banksel	INDF
;............................
		nop
		return
;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;--- INICeknek itten van vége ---;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;
;
;
;				 
;===================================================================================
;%%%%%%%%%%%%%%%%%%%%%%-- késleltetõk az 1.lapon --%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
;-----------------------------------------------------------------------------------
;RRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRR
msec_600_11
		movlw	d'60'		; 60*10=kb.600 msec---> pontosan 600msec.	
		goto	enter_to_delay_11
msec_100_11
		movlw	d'10'		; 10*10=100 msec---> pontosan 100msec.
;
enter_to_delay_11;............... delay by W
	banksel	delay_cntr_bank		; 2.bank
		movwf	delay_cntr1		; W*10 msec: külsõ ciklusszámláló	
		movfw 	INTCON			; minden bankban elérhetõ.		
		movwf 	intcon_temp		; ez a COMMON bankban van!
		bcf   	INTCON,GIE		; INTCON minden bankban elérhetõ!!!
		btfsc 	INTCON,GIE		; mert a BCF alatt is jöhet megszakitás, és annak vége 1-re teszi a GIE-t!
		goto  	$-2		
outcycle_11;:::::::::::::::::::::
		movlw	d'242'			; a kb.-helyes érték IRQ-nélküli-üzem esetén!!!!
		movwf	delay_cntr_basic	; legbelsõ-ALAP-számláló (ez van a TMR0 helyett!).
		movlw	d'52'			; a kb.-helyes érték IRQ-nélküli-üzem esetén!!!!
		movwf	delay_cntr2		; belsõ ciklusszámláló: igy egy belsõ ciklus= 10 msec-ig tart!		
inercycle_11;................
		decfsz	delay_cntr_basic,f	; ALAP lejárt?
		goto 	$-1			; még nem.
		decfsz	delay_cntr2,f		; belsõ lejárt?
		goto	inercycle_11; még nem.
;............................
		decfsz	delay_cntr1,f		; külsõ ciklusszámláló lejárt?		
		goto	outcycle_11	; még nem.
;::::::::::::::::::::::::::::::::
	banksel	DCC_bank		;-->alábbiak az IRQ fenti kikapcsolása miatt ajánlatosak!!!!
		clrf	packet_status	; új vétel elölrõl indul...
		bcf		pkt_room_free	; ...és lehet új vétel...
		bcf		equal_rx		; ...nomeg nem-azonos lesz.
		clrf	main_cntr.4msec	; ezt sem árt nullázni.
	banksel INDF
		clrf	TMR0			; timer-0 nullázása.
		bcf		t0ovr			; túlcsordulás-jelzés törlése.
		bcf		dir_changed		; NAGYON FONTOS: törölni kell, hogy ODA újra CSAK egy új "speed/dir"-irányváltó parancs vétele után jöjjön!!!!	
		movfw 	intcon_temp		; ez a COMMON bankban van.
		movwf 	INTCON			; minden bankban elérhetõ!!
		return
;RRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRR
;===================================================================================
;%%%%%%%%%%%%%%%%%%%-- késleltetõk az 1.lapon VÉGE --%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
;-----------------------------------------------------------------------------------
;
;
;
;









	ORG	0x0EFE
		nop
		RESET
;
;11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111------------------------------------------------
;11111111111111111111111111111 --- itt van vége az 1. lapnak --- 1111111111111111111111111111111111111111----- EGYELÕRE !!
;11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111------------------------------------------------
;
;
;
;
;
;
;%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
;%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
;%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

; TÁROLT ADATOK A PROGRAM-EEPROM-ban: pl. EFFEKT-táblák, sebesség-átkódoló-táblák, stb.)	 
;--------------------------------------------------------------------------------------------------------------------------------
;-----------------------------------------------------------------------------------------
SLOW_FADE_pwm_tabla_forLED	ORG	0x0F00	; ---->ez egy idõben egyenletesen növekvõ fényerõt biztosit LED-lámpák számára!!!! 	SOFT-PWM-es!										
;										; ennek NEM MUSZÁJ $xx00-ánál(bank-határnál) elhelyezkednie!!!
	DE	00,01,01,01,01,01,01,01,01,02,02,02,02,02,02,03
	DE	03,03,03,03,03,04,04,04,04,04,04,05,05,05,05,05
	DE	06,06,06,06,07,07,07,08,08,09,0A,0B,0C,0D,0E,0F
	DE	10,11,13,15,17,19,1C,1F,22,25,29,2D,31,35,3A,3F		; $0F3F-en a vége.
;-----------------------------------------------------------------------------------------
;-----------------------------------------------------------------------------------------
GYRAduty_tabla	ORG	0x0F40	; ---->ez egy NEM-egyenletesen növekvõ/csökkenõ LED-es fényerõt ad, ~1,5 másodperces periódussal!!!! SOFT-PWM-es!
;							; ennek egy lapon belül(256 bájton belül) kell elhelyezkednie!!!
	DE	0E,09,06,04,02,01,01,01,01,01,01,01,01,01,01,01
	DE	01,01,01,01,01,01,01,01,01,01,02,02,03,04,05,06
	DE	08,0A,0D,10,14,18,1D,22,28,2D,32,36,39,3B,3D,3F		; $0F6F-en a vége.
;-----------------------------------------------------------------------------------------
DITCHduty_tabla	ORG	0x0F70	; ---->ez egy NEM-egyenletesen növekvõ/csökkenõ LED-es fényerõt ad, ~1 másodperces periódussal!!!! SOFT-PWM-es!
;							; ennek NEM muszáj $xx00-ánál(bank-határnál) elhelyezkednie!!! 
	DE	01,01,01,02,02,03,03,04,04,05,05,06,07,08,09,0A
	DE	0B,0C,0D,0E,10,12,14,17,1A,1D,21,25,2A,30,37,3F		; $0F8F-en a vége.
;-----------------------------------------------------------------------------------------
MARS_pwm_tabla	ORG	0x0F90	; ---->ez egy NEM-egyenletesen növekvõ/csökkenõ LED-es fényerõt ad, ~1 másodperces periódussal!!!! SOFT-PWM-es!	
;							; ennek NEM MUSZÁJ $xx00-ánál(bank-határnál) elhelyezkednie!!!
	DE	01,01,02,02,03,04,04,04,05,05,06,07,08,09,0A,0B
	DE	0C,0D,0E,10,11,12,13,15,17,1A,20,27,2E,35,3C,3F		; $0FAF-en a vége.
;-----------------------------------------------------------------------------------------	 
;-----------------------------------------------------------------------------------------
acce.dece_rate_tabla_forEngMode	ORG 0x0FB0	; ---->ez adja meg az "actual_accel.decel_rate" értékét a mindenkori "new_speed" értéke alapján!
											; ennek NEM MUSZÁJ $xx00-ánál(bank-határnál) elhelyezkednie!!!
	DE	.30, .29, .28, .27, .26, .25, .24, .23, .22, .21, .20, .19, .18, .17, .16	;<-- kb. másodpercekben adja meg a 0.-ról 28.-ra gyorsulás,...
;	  	 1.	  2.   3.   4.	 5.	  6.   7.   8.	 9.	  10.  11.  12.  13.  14.  15. <-- a parancsban vett "new_speed" értékei.
	DE	.15, .14, .13, .12, .11, .10, .09, .08, .07, .06, .05, .04, .03				; ... illetve a 28.-ról 0.-ra lassulás idejét.
;		 16.  17.  18.  19.  20.  21.  22.  23.  24.  25.  26.  27.  28.	 		; <--$0FCB-n van.
;-----------------------------------------------------------------------------------------	 
speed.256_tabla	ORG	0x0FD0	; 256-ra normalizált sebességtábla! Ennek alapján kalkulálja a "target_mV" értéket az EEPROM-beli mV-táblából!! 
;							; ennek NEM MUSZÁJ $xx00-ánál(bank-határnál) elhelyezkednie!!!
	DW  0000,0005,000B,0012,0018,001F,0026,002D,0035,003C,0044,004D,0055,005E,0067,0070	;<---15.(~15,7 km/óra)
;	  	0.	 1.	  2.   3.   4.	 5.	  6.   7.   8.	 9.	  10.  11.  12.  13.  14.  15.
	DW	007A,0083,008D,0098,00A2,00AD,00B8,00C3,00CF,00DA,00E6,00F3,00FF	;<---28.(~25 km/óra)	; <--$0FEC-n van.
;		16.  17.  18.  19.  20.  21.  22.  23.  24.  25.  26.  27.  28.	
; ez a tábla a következõ képlet alapján készült: 	new_speed.256=	{[146 - (28 - new_speed) * 2] * new_speed} / 16
;-----------------------------------------------------------------------------------------
SPEED.dep_tabla	ORG	0x0FF0	; ennek NEM MUSZÁJ $xx00-ánál(bank-határnál) elhelyezkednie!!!
	DE	00FA,00EA,00DB,00CB,00BC,00AC,009C,008D	; megfelel: 2000,1875,1750,1625,1500,1375,1250,1125 msec-onkénti villantásnak.
	DE	007D,006D,005E,004E,003F,002F,001F,0010	; megfelel: 1000,0875,0750,0625,0500,0375,0250,0125 msec-onkénti villantásnak.	; <--$0FFF-en van.
;-----------------------------------------------------------------------------------------
;
;	ORG	0x0FFE
;		nop
;		RESET	;====>> de ez ITT már nem fért ide!!!!!!!!
;%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%		
;%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
;%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
; The 12F1840 has 256 bytes of non-volatile EEPROM, starting at address 0xF000
;------------------------------------------------------------------------------
	ORG 0xF000
DEC_adr	DE  d'25' 	; CV1	; ennek a SOGLIOLA-mozdonynak a saját címe!!!!
;  
Vstart	DE  d'008'	; CV2
;
Accele  DE  d'08'	; CV3-----> ezzel az értékkel ~8,2sec-ig tart mig az "accel.decel_speed.load_control"-rutinban a "step_cntr.256"-számláló...
;								; ...0-ról(==0.sebesség) 255-re(==28.sebesség) növekszik! 44us * 91(=4,004ms) * 8(=32,03ms) * 255 = 8168,2msec. 
Decele  DE  d'06'	; CV4-----> ezzel az értékkel ~6,1sec-ig tart mig az "accel.decel_speed.load_control"-rutinban a "step_cntr.256"-számláló...
;								; ...255-rõl(==28.sebesség) 0-ra(==0.sebesség) csökken! 44us * 91(=4,004ms) * 6(=24,02ms) * 255 = 6126,1msec. 
Vhigh   DE  d'255'	; CV5
;
V_mid   DE  d'118'	; CV6
;
		DE  b'00101010', d'13'	; CV7+CV8--->vers-NO[(202)2.év-10.hó], manuf-ID-->DIY-dekóder!!
;
PWMtot	DE	b'11011111'	; CV9---> total PWM period in usec. Usec= (131+mantissza*4)*2^exp. Ahol: mantissza=0...4 bitek, exp=5...7 bitek.
;Namármost itt: exp="110", aholis "1"=negativ a kitevõ, "10"=2; mantissza="11111"==31. Igytehát: (131+31*4)*2^(-2)==63,75us~64usec-->15625 Hz!!
;
spd.ld_CTRLcutout	DE	d'255'	; CV10: ezen érték felett már nincsen sebesség/terhelés-szabályozás!--> Tehát most mindig van szabályozás.
packet_TO			DE	d'000'	; CV11: idõtartam, amin belül érvényes paketot kell vennie, különben ANALÓGra áll át. Ha ==0, akkor nincs átállás!
;
powSRCconv			DE	b'00000001'	; CV12: alternate-POWER módja--->ANALÓGra fog átállani!
altMODfnc_8_1		DE	b'00000000'	; CV13--> FUNC 8...1 enab/disab amikor alternate-POWER módban van.
altMODfnc_12_9.rL_fL DE	b'00000000'	; CV14--> FUNC 12...9 és bwdLAMP+fwdLAMP enab/disab amikor alternate-POWER módban van.
			DE  d'000', d'000'	; CV15-->decoderlock elõválasztó, CV16-->decoderlock cim.
;
ADV_adr 	DE  0xCF, 0xB9	; CV17-->extended-adrHI(értéke CSAK: #C0...#E7 lehet, including!), CV18-->extended-adrLO(bármi lehet).
; 							  A tényleges cim most: CFB9-C000=0FB9==4025dec--> 4000+CV1	(megjegyzés: E7FFmax-C000=27FF==10239dec)
;
CONSISTadr	DE  b'00000000'	; CV19:---> 6...0 bitek adják a cimet(pl. annak a LOCOnak a CV1-es cimét, amelyikkel EGYÜTT-dolgozik EZ a LOCO).
;							; a 7.bit adja meg a RELATIV irányt Consist-módban. Ennek a bitnek az értelme és jelentése azonos a CV29 0.bitjével!!		
			DE  00		; NMRA-reserved		
consADRfunc_8_1			DE  b'00000000'	;CV21.-->Consist-cimre-aktivak(bit==1)-->F8...F1. A cimet érzékeli a "cmd_forConsist_addr"-bit!
consADRfunc_12_9.rL_fL	DE  b'00000011'	;CV22.-->Consist-cimre-aktivak(bit==1)-->F12...F9+Lbwd+Lfwd. A cimet érzékeli a "cmd_forConsist_addr"-bit!
;							; 1./0.bitek=="11"-->hogy a vonó-LOCO(vagy vezérlõkocsi) lámpa-bekapja esetén a zárófény is kigyúljon a toló-LOCOn!!!!
;
Accel_adj	DE  d'00'	; CV23
Decel_adj	DE  d'00'	; CV24
step@Vmid	DE  d'144'	; CV25: step-nr for Vmid(==>16.step-nél van a Vmid, tehát: 128+16=144).
			DE	00		; NMRA-reserved	
;	
autoSTOP_enab_disab	ORG 0xF01A	; ===> CV27: az ABC-t egyáltalán engedélyezõ NMRA-konfigurációs bájtjának helye !!
	DE  b'00000001'	; 0.bit==1-->enabled auto-stop, ha "ABC esetén a jobb sinen nagyobb pozitivot mérek, mint a balon".
					; 			 Ami azonos jelentésû azzal a ténnyel, hogy a JOBB-SIN van megszakitva!!!!	Ez a szabványos eset!
					; 1.bit==0-->disabled auto-stop, ha "ABC esetén a bal sinen nagyobb pozitivot mérnék, mint a jobbon". 
					; 			 Ami azonos jelentésû azzal a ténnyel, hogy a BAL-SIN van megszakitva!!!!	
					; Ha mindkét bit==1, akkor MINDKÉT irányban ABC-STOP engedélyezett, bár csak az egyik(bármelyik) sin van megszakitva!! 		 
					; Az összes egyéb auto-stop disabled!		ÁMDE EBBEN A LOCO-BAN NINCS ABC-LEHETÕSÉG!!!!!!!!
;
	DE  b'00000000'	; CV28-->valamennyi bi-directional-communication disabled.	
;
;
DECODER_config	ORG 0xF01C ; ===> CV29: a LOCO-dekóder konfigurációs bájtjának helye !!!!
	DE  b'00010010'	; 0.bit=0-->rel irány Decoder-módban: normál, 1.bit=1-->lámpa helye: func-one-gp==28speed-step, 2.bit=0-->power-conv disabled,
					; 3.bit=0-->BIdir-comm disabled, 4.bit=1-->speed-tábla alkalmazva, 5.bit=0-->1 bájtos cimzés él,
					; 6.bit=0-->NMRA reserved, 7.bit=0-->dekoder type=multifunction.
;
;
	DE  d'000', d'000', d'000'	; CV30-->ERROR-infó, CV31-->index-HI, CV32-->index-LO.
;
Fx_output_loc	ORG 0xF020 ; CV33...CV46-ig területen a lámpákhoz és funkciókhoz rendelt kimenetek bitmintái !!!!
lamps_output_loc
	DE      b'00000001' ,     b'00000010' ,  b'00000100' ,  b'00001000' ,  b'00010000' ,  b'00100000';<--(CV38) in FUNC-ONE GRP
;     	LAMP-rht[FL]=RA0, LAMP-lft[FL]=RA1, [F1]= semmi  , [F2]= semmi  , [F3]= semmi  , [F4]= semmi
;	FIGYELEM!--> az FL+FL+F1...F4-ben lévõ bitek nem valódi portbitek: csak a "melyik FX vezérli melyik funkciót" megállapitására szolgálnak!!!!
;	Egymás között cserélgethetõek!!		Valódi portbitekké a FUNCTION-ONE-GROUP végrehajtása során válnak!!!!	
;					
	DE	b'00000001' ,      b'00000010'       ,     b'00000100'	   , 	  b'00001000'	;<--(CV42) in FUNC-TWO GRP
;	   F5= semmi    , F6= SHUTTLE-mód on/off , F7=DIR.CHG_@ENG-mód , F8=ENG-mód on/off  
;	FIGYELEM!--> az F5...F8-ban lévõ bitek nem valódi portbitek: csak a "melyik FX vezérli melyik funkciót" megállapitására szolgálnak!!!!
;	Egymás között cserélgethetõek!!		Valódi portbitekké a FUNCTION-TWO-GROUP végrehajtása során válnak!!!!	
;
	DE	   b'10000000'  ,  	b'01000000'	   ,   b'00100000'   ,    b'00010000'	;<--(CV46) in FUNC-TWO GRP
;		 F9=GYRA-on/off , F10=DITCH-on/off , F11=MARS-on/off , F12=SPD-DEP.-on/off 
;	FIGYELEM!--> az F9...F12-ben lévõ bitek nem valódi portbitek:  csak a "melyik FX vezérli melyik effektet" megállapitására szolgálnak!!!!
;	Egymás között cserélgethetõek!!		Valódi effektekké az EFFEKT-RUTINOK végrehajtása során válnak!!!!
;
;
; ---------------------------innentõl (CV47==$2E) egészen CV64==$3F-ig(beleértve)----> MANUFACTURER UNIQUE(ez most ÉN vagyok) lehet!!
;
üresek_1	ORG 0xF02E
	DE  00, 00 	; ezek itt üresek még: CV47 és CV48                 
;
;
LOAD_REGulation	ORG 0xF030 ; CV49---> fontos configuráló-bitek vannak itten !!
autoSTOP_config
BASIC_acknoledge
ENG_control
GENERAL_config
	DE  b'00011101'	
	; 0.bitjén 1-el jelzi, hogy ENGEDÉLYEZETT a terhelés-szabályozás(BEMF-control) a SOGLIOLA-ban!!
	; 1.bitjén 0-val jelzi, hogy a DCC-szignált a JOBB-kerékrõl veszi a dekóder! SOGLIO-nál ez az eset!!!!	Ha az 1.bit==1, akkor a BAL-kerékrõl!
		; és a SOGLIO által vontatott INTEGETÕS-WAGON-nál is ezt állítjuk be, bár az a WAGON a BAL-kerékrõl veszi a DCC-t--> de ott nem számít!!!!
		; ---->>HARDVER által megszabott, TILOS átirni!!!!	ÁMDE: a "refresh_RAM" rutinban a CV29:0.bitje alapján kifordulhat, de csak a RAM-ban!!
	; 2.bitjén enabled az INTEGETÉS automatikus bekapcsolása HÁTRA-irányú mozgásnál, CSAK az INTEGETÕ-WAGON számára!!
	; 3.bitjén enabled a DITCH-LIGHT-EFFEKT automatikus bekapcsolása a SOGLIOLA számára, ha a SOGLIOLA mozgásban van!!
	; 4.bitjén enabled az érintkezési hiba miatti leállás utáni feléledéskor történõ GYORS LEKEZELÉS(speed.dir/FL.FX/effectBITS megõrzése)!! 
	; 5.bitje alapján enab/disab az INGA-JÁRAT üzemmód a SOGLIOLA számára is, és az INTEGETÕ-WAGON számára is!!
	; 6.biten enab/disab a BASIC ACKNOLEDGE-t(vagyis a 6msec-os áram-impulzust!)===> ==1-el lehet tiltani "CV-verify"-nál a folyamatos villogást!!
	; 7.biten enab/disab az ENGINEERING-CONTROL-MODE, vagyis a Mozdonyvezetõ Üzemmódot a SOGLIOLA számára!!
;
;
Kpff_PDFF	; CV50--->	a PDFF-szabályozás "elõre-tápláló" alapjel-szorzója(==Kpdff)			
	DE .080				; ennek a módositása változtatta észrevehetõen a sebességeket:...
;						; ...értéke pl. Sr.2-ben=180, ANNA-ban=100, MZ-1420-ban=165, ER-20-ban=174, BR-80-ban=90, N@br218-ban=145!!!
;		
Kp_PDFF		; CV51---> a szabályozás arányos (proporcionális) kimenõjel-szorzója(==KP)
	DE .100				; értékei pl. Sr.2-ben=120, ANNA-ban=130, MZ-1420-ban=130, ER-20-ban=130, BR-80-ban=50, N@br218-ban=130 !!!
;		
Ki_PDFF		; CV52---> a szabályozás integráló hibajel-szorzója(==KI)
	DE .120				; értékei pl. Sr.2-ben=130, ANNA-ban=120, MZ-1420-ban=120, ER-20-ban=120, BR-80-ban=80, N@br218-ban=120 !!!
;	
PWM_mode	; CV53---> 7.bit:EMFcontrol-enab az 1.bankban(==CV49/0.bitjével), 6.bit: PWM-HF-mód enab, 5.bit: "analog_PWMmode"-flag,... 
	DE  b'11000000'	 ; 4. ...0.bitek: ha a "target_mV" ez alatt van, akkor 'LOfreqPWM'-re vált át!--> Tehát most sohasem vált 'LOfreqPWM'-re.	
;
;
;	CV54($35)...CV63($3E) még üresek!!!!!!!!
;
;
effect_BITs_OnOff	ORG 0xF03F	; CV64($3F)--> az effektek INDULÁS-kori be/ki-kapcsoló bitjeit tartalmazza!
	DE  b'00000000'	; 7.bit: GYRA, 6.bit: DITCH, 5.bit: MARS, 4.bit: sebességfüggõ sûrûségû impulzusok, 3./2./1./0.bitek:még semmi!!
;
;
; ---------------------------ezzel van vége a MANUFACTURER UNIQUE-oknak!!----------------------------------------------
;
kick_start_PWM ORG 0xF040 ; CV65($40)-->kick-start: az 1.sebességlépés PWM(MSB)-jéhez egy idõlegesen hozzáadott PWM(MSB)-értéket tartalmaz!
	DE  d'08'	; de ennek itt nincsen jelentõsége, mert MINDIG használja a terhelés-szabályozást!!
forward_trim	; CV66---> 
	DE	d'00'  	; ez azt jelenti hogy NINCSEN forward-trim használva!
; 
mV.256_tabla	ORG 0xF042 	; CV67...CV94 között a 28 lépéses sebességtábla van(vagyis a lépésekhez tartozó "target_mV"-értékek) !!!!
;		1. sebesség: ~1,4 km/óra==0,44cm/sec
; CV-->	 67					  70						  74						  78				   81
	DE	d'08', d'08', d'21', d'21', d'21', d'43', d'43', d'43', d'66', d'66', d'66', d'91', d'91', d'91', d'118';<---15.(~11,5km/óra==3,7cm/sec)
	DE	d'118', d'118', d'148', d'148', d'148', d'181', d'181', d'181', d'216', d'216', d'216', d'255', d'255' 	;<---28.(~25km/óra==8,0cm/sec)
; CV-->  82								 86								 90								 94
;
;???????????????????????????????????????????????????????????????????????????????????????????????????????????????????????????
;		--->fentiek: három helyen történõ módositással a "RIVAROSSI__mv_parabola.prt.2" szerint számitva!!!! 
;======>>>>>FIGYELEM: a fenti tábla fokozatosan redukálva(1:1 ... 245:255 arányban) lesz kitöltve a RAM-ba a "refresh_RAM" folyamán!!!!!!!!
; Így:  d'08', d'08', d'20', d'20', d'20', d'41', d'41', d'41', d'63', d'63', d'63', d'87', d'87', d'87', d'113' 
;		d'113', d'113', d'142', d'142', d'142', d'173', d'173', d'173', d'207', d'207', d'207', d'245', d'245'
;
reverse_trim	; CV95($5E)---> 
	DE  d'00'	; ez azt jelenti hogy NINCSEN reverse-trim használva!
;
;----------------------------------------------------------------
; innentõl $5F...$67 (CV96...CV104) Reserved by NMRA for future use!!
;----------------------------------------------------------------
	ORG 0xF068  ; user identifier: 2 bájt (CV105,CV106)
	DE  "MJ"
;----------------------------------------------------------------
; innentõl $6A...$6E(CV107...CV111) Reserved by NMRA for future use!!
;----------------------------------------------------------------
;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; innentõl (CV112==$6F) egészen CV256==$FF-ig(beleértve)----> megint MANUFACTURER UNIQUE(ez most ÉN vagyok ám) lehet!!
;
	ORG 0xF06F	; CV 112...CV 256----> for manufacturer use!
shift_forGYRA
	DE  0014	; CV112--> a GYRA-effekt eltolási értéke: a JOBB késése a BAL-hoz képest!	Most nem #4E, mert itt csak 64-ig megy a számláló!!
lamps_dimmer
	DE  00F0	; CV113--> az ELSÕ és HÁTSÓ Jobb és Bal fõ-világitás fényereje együtt álliható be: 00...#FF között!
;
;
reductionRATE_for_targetMVinRAM	; CV114: a mV-tábla(CV67...CV94) RAM-ba töltésekor(a "refresh_RAM"-rutinban)...
								;		... ehhez az értékhez igazodva történik a redukció -- FOKOZATOSAN!!	
	DE	.245		; a 28.sebességlépés esetén ekkora --REDUKÁLT-- mV-ot kell elvárni a BEMF-nél az ADC-bõl!!	-->dec255 esetén nincs redukció!
;					; a jelenlegi CV50/51/52 beállításokkal(a JÓ lassú-menethez kellenek) redukálás nélkül túl nagy volt a végsebessége!!!!
;
maxPWM_forLOfreq	; CV115: LO-freq-PWM esetén ez az érték kerül a motorra, mint MAX-DUTY for CCPR1L @15625Hz-el!!	A min pedig: #00!
	DE	.160		; Elõször csak dec100 volt, hogy ne csörögjön túlságosan. De ekkor kb. a 18. sebességtõl már nem tudott gyorsulni!!!!
;					; csakhogy ez még az E.69-re vonatkozott!!!!!!!!
;
INTx16_limit_EEPROM	; CV116: ezen sebességlépéshez(00. ... 28.) tartozó "target_mV"-értéknél és alatta 16-szorosára nõ a KI hatása...
	DE	.00			;		...--> a "refreshRAM"-ban ".256"-ra(ha van akkor a redukált .256-ra) átszámítva!
PROx16_limit_EEPROM	; CV117: ezen sebességlépéshez(00. ... 28.) tartozó "target_mV"-értéknél és alatta 16-szorosára nõ a KP hatása...
	DE	.04			;		...--> a "refreshRAM"-ban ".256"-ra(ha van akkor a redukált .256-ra) átszámítva!
;
;
xxx		ORG	0xF075
	
;
;..................................................................
;	ORG 0xF080	==> itten lehetnének elterülve ESETLEG a CV256-os mûvelettel bemérés céljából inditott SPECIAL COMMANDOK eredményei!!!!
;	ÁMDE: most ITT mások vannak!!!!
;..................................................................
;
;----------------------------------------------------------------------------------------------------------------------------------
;----------------------------------------------------------------------------------------------------------------------------------
;----------------------------------------------------------------------------------------------------------------------------------
;----------------------------------------------------------------------------------------------------------------------------------	
;
;
current_SHT.LENGTH	ORG	0xF080	; CV129($80)--> a JELENLEG ÉRVÉNYES SHUTTLE-ÚTHOSSZ FELE van itt!!!!
	DE	d'050'	; a most használt ingázási úthossz: 100 cm!!
;
	ORG	0xF081	; CV130-tól vannak a különféle TELJES SHUTTLE-ÚTHOSSZAKhoz tartozó TELJES MOZGÁSI IDÕK a 3db sebességlépés függvényében!!!!
;				; Valamint a 3db sebességlépéshez tartozó HÁTRAMENETI KORREKCIÓS IDÕK értékei is!!!!
;				; ÚTHOSSZ felezve megadva: max 500cm, min 100cm lehet!!	Az IDÕK ÖTVEN-szerese van megadva másodpercben,...
;				; ...mivel a TIMER.1 számláló 0,02 másodpercenként(==20msec) lépik felfelé hardveresen!!
;
TIMEs.x2_for100cmLENGTH	; CV130-on kezdõdik==$81, és $8A-ig tart.
	DE	.050, 	000E,0030,	0007,0011,	0004,0070,			0070,			000C,			000B			; már kimért értékek!!!!	
;	length/2	06.seb	   	12.seb 		18.seb	 			BWDcorr_@06.	BWDcorr@12.		BWDcorr@18.		
;	CV130		CV131/132	CV133/134	CV135/136			CV137			CV138			CV139
;
TIMEs.x2_for328cmLENGTH	; CV140-en kezdõdik==$8B, és $94-ig tart.
	DE	.164, 	002F,00FD,	0016,00DA,	000E,0042,			00F4,			0034,			0024			; még csak számított értékek!!
;	length/2	06.seb	   	12.seb 		18.seb	 			BWDcorr_@06.	BWDcorr@12.		BWDcorr@18.			
;	CV140		CV141/142	CV143/144	CV145/146			CV147			CV148			CV149
;
TIMEs.x2_for194cmLENGTH	; CV150-en kezdõdik==$95, és $9E-ig tart.
	DE	.097, 	001C,0066,	000D,008E,	0008,0089,			00BA,			001F,			0015			; még csak számított értékek!!
;	length/2	06.seb	   	12.seb 		18.seb	 			BWDcorr_@06.	BWDcorr@12.		BWDcorr@18.			
;	CV150		CV151/152	CV153/154	CV155/156			CV157			CV158			CV159		
;
;
;
xxxx	ORG	0xF0A0	; CV161--> innentõl még üres egészen $F0B2-ig!!!!





;
;iiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiii
;ALÁBBIAK CSAK AZ INTEGETÕ-ben HASZNÁLATOSAK, ÁMDE A "SOGLIOLA"-ba IS BEÍRÓDNAK--> EZÉRT EZ ITT TILTOTT TERÜLET !!!!!!!!
	ORG	0xF0B3	; ==CV180
XXX_WAVING
	DE	0xFF	; CV180==> jelenleg még semmire sem használt!!!!!!!! 	
coil_DUTYmax.EE
	DE	.130	; CV181--> a maximális kar-felemeléshez kimért érték.
coil_DUTYmin@NORMAL.EE
	DE	.010	; CV182--> normál lengetésnél idáig ereszkedik le a kar.
coil_DUTYmin@QUICK.EE
	DE	.030	; CV183--> gyors lengetésnél idáig ereszkedik le a kar.
normalWAVINGperiod.EE
	DE	.028	; CV184--> normál integetéskor a fel/le-mozgatás egyetlen PWM-léptetésének idõ-szorzója(tényleges idõ= 484usec * CV184). 
				; a FÉL karmozgás(fel vagy le) átlagos ideje így: ~813 msec!!	(ha: "coilDUTYmax"==.160 és "coil_DUTYmin"==.03!)
				; véglegesen a jelenlegi adatokkal(max==.130 és minNORMAL==.010 és NORMALperiod==.028) hardverben kimérve...
				; ...egy teljes fel-le lengés a ~450msec szünettel együtt==> 1,96 sec!!!! 
quickWAVINGperiod.EE
	DE	.022	; CV185--> gyors integetéskor a fel/le-mozgatás egyetlen PWM-léptetésének idõ-szorzója(tényleges idõ= 484usec * CV185). 
				; a FÉL karmozgás(fel vagy le) átlagos ideje így: ~639 msec!!	(ha: "coilDUTYmax"==.160 és "coil_DUTYmin"==.03!)
				; véglegesen a jelenlegi adatokkal(max==.130 és minQUICK==.030 és QUICKperiod==.022) hardverben kimérve...
				; ...egy teljes fel-le lengés==> 0,98 sec!!!! 
PAUSEperiod.EE
	DE	.118	; CV186--> normál mozgásnál az alsó helyzetben eltöltött szünet-idõ szorzója(tényleges idõ= 484usec *8 * CV186).
				; így az alsó helyzetben eltöltött szünet-idõ MINDÍG: ~451 msec!!  
; 
lumin_forCABIN	; CV187--> a hátsó BODEGA SOFT-PWM-es fényereje van itt!
	DE	.100	; ez az érték majd 4-el osztva lesz felhasználva az IRQ-ban!!
lumin_forBL		; CV188--> a hátsó (egyetlen) vörös VÉGZÁRFÉNY SOFT-PWM-es fényereje van itt!
	DE	.060	; ez az érték majd 4-el osztva lesz felhasználva az IRQ-ban!!
;
OSC.corr_forTIMERs	; CV189--> szükség esetén itt állíthatjuk be a FÕ rendszer-oszcillátor frekvenciáját, hogy azonos legyen a SOGLIOLA-éval!!!!
	DE	b'00000000' 
;iiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiii
;
XXXX	ORG	0xF0BD	; CV190--> innentõl még itt is üres egészen $F0CF-ig!!!!


;
;
;
;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
XXXXX	ORG	0xF0D0
	DE	00ff		; CV209--> üres byte!
;
ACCE.DECE_timer_@SH	; CV210: ez lesz a SHUTTLE-folyamat gyorsulási/lassulási egy-lépés idõzítõje(*4msec)[alap, mert a hosszal növekedik].
	DE	d'02'		; 160cm-ig(beleértve)=02;	160...240cm-ig(beleértve)=03;	240cm felett=04.	
waitingTIME_atSTATIONs
	DE	d'06'		; CV211: a lelassulás utáni várakozási idõ másodpercben, mielõtt újra felgyorsulni kezd a LOCO.
					; De ehhez még hozzáadódik az irányváltás-kori ~3,5 másodperces várakozási idõ!!
;
;
;		
	ORG	0xF0D3
EPROMadres_for_contactFAIL	; CV212(#D3): itt adhatjuk meg, hogy az alábbi helyzet-tárolások melyik EEPROM-cellán kezdõdjenek!!
	DE	d'213'-1	; --> jelenleg a CV213-tól kezdõdik a kontakt-hiba fellépésekor érvényes "spd.dir_cmd"/"FL.FX_cmd"/"effect_BITs" tárolása.
;	; ====>>EZT CSAK IGEN ÓVATOSAN CV-ÍRJAD--> CSAK AKKOR, HA A CV213/214/215 HELYEKET ÁT KELL HELYEZNI PL. CV216/217/218 CV-CÍMEKRE!!!!!!!!
;
spd.dir_cmd_fromEPROM	; CV213/216/219/222(#D4/D7/DA/DD): itt "spd.dir_cmd"-tárolva kontakt-hiba utáni újra-bekap/illetve POWER-ON-RESET számára!
	DE	b'11000000'		; a programozáskori átrendezett alap-állapot--> ELÕRE-irány és NULLA-sebesség! 	
;							; HOZZÁ NE MERJÉL NYÚKÁLÓDANI, VAGYIS EZT SOSE CV-ÍRJAD!!!!!!!!
FL.FX_cmd_fromEPROM	; CV214/217/220/223(#D5/DD8/DB/DE): itt "FL.FX_cmd"-tárolva kontakt-hiba utáni újra-bekap/illetve POWER-ON-RESET számára!
	DE	b'00000000'		; a programozáskori átrendezett alap-állapot--> F1...F4 kikapcsolva és FL/Lbwd+Lfwd is kikapcsolva!
;							; HOZZÁ NE MERJÉL NYÚKÁLÓDANI, VAGYIS EZT SOSE CV-ÍRJAD!!!!!!!!
effect_BITs_fromEPROM	; CV215/218/221/224(#D6/D9/DC/DF): itt "effect_BITs"-tárolva kontakt-hiba utáni újra-bekap/illetve POWER-ON-RESET számára!
	DE	b'00000000'		; a programozáskori alap-állapot--> minden EFFEKT kikapcsolva!
;							; HOZZÁ NE MERJÉL NYÚKÁLÓDANI, VAGYIS EZT SOSE CV-ÍRJAD!!!!!!!!
;
;
;======================================================================================================================================		
	ORG 0xF0E0   ; ==CV225-tõl: saját bejegyzésem (név és dátum)
	DE  "margitai janos 2022 okt"	; $E0...$F6 között.

	ORG 0xF0F8   ; itt lesz õrizve a FÕ konfigurációs bájt EREDETI (gyári-hihi) értéke!!!
	DE  b'00010010'  ; irány=normál, lámpa=func-one-gp==28speed-step, power-conv=disabled, bidir-comm=disabled,
					 ; speed-table=alkalmazva, addressing=1 bájt, dekoder type=multifunction 
;
;==============================================================================================================


;
;%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
;%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
;%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
;
	END               ; directive: 'end of program'
;
;NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN
;EEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEE
;MMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMMM
;
;
;ÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕ
;_______________________________________________________________________________________________________________________________________________
;_______________________________________________________________________________________________________________________________________________
;
d' ITT A SZIMULÁTORBAN KIPRÓBÁLVA FASZÁN VESZI AZ ALÁBBI CSOMAGOKAT A MEGADOTT IDÕKKEL:'
;
;	dccSPED-csomagot: 	58/100 (6,5msec),	52/90,	64/90,	58/100-elölhülye,	58/150,	58/200
;	dccFLF3F1-csomagot:	58/100 (6,0msec),	52/90,	64/90
;	dccCV-csomagot:		58/100 (10msec ),	52/90,	64/90
;	dccIDLE-csomagot:	58/100 (5,8msec),	52/90,	64/90
;	dccRESET-csomagot:	58/100 (7,4msec),	52/90,	64/90
;	dccSERVmode-csomag:	58/100 (8,5msec),	52/90,	64/90
;	dcc 5x0-csomagot:	58/100 (11msec ),	52/90,	64/90
;	dcc 5x1-csomagot:	58/100 (7,5msec),	52/90,	64/90
;
;	dcc_FeExBiStCoShFo-csomagokat:		58/100 (8,0msec)
;	dcc_FeExBiStCoLgFo-csomagokat:		58/100 (10msec )	
;	az B-A-B és C-A-C csomagváltást:	58/100 
;	a L4A2_equSPD csomagváltást:		58/100
;
;	long2, long3_cim2, long4_cim2 (8,0msec), long6 (10,5msec), long6_cim2 (10,5msec), long7, long7_cim2 csomagokat:	58/100
;...............................................................................................
;...............................................................................................
; Az "accel.decel_speed.load_control"-rutinba 45...63usec-onként jut el EBBEN a FÕPROGRAMBAN!! Ez növekedhetik!!!!
; Az ADC-mérések inditása---> 15,04msec...15,14msec között változó idõnként történik MINDEN DCC-idõnél!!
; Az "Effekt_operation" meghivása---> 3,99msec...4,06msec között változó idõnként történik MINDEN DCC-idõnél!!
; A "BEMF_measure.set_motorPWM_inIRQ"-rutinba bejutás 21usec/23usec/44usec-onként váltakozva történik MINDEN DCC-idõnél!!
; Az IRQ-ban a "BEMF_measure.set_motorPWM_inIRQ"-rutinba belépésenként a "BEMF_meas_period_cntr"-számláló és a "main_cntr.4msec"-számláló...
;	...legtöbbször csak EGYET lépett, de néha elõfordult 2-es lépés is!!!!
; A "BEMF_measure.set_motorPWM_inIRQ"-rutinban a "MOTOR_ON"-hoz eljutás---> 21usec/23usec/44usecusec-onként történik!!
; A motor-leállitás ideje---> 2,40msec az 58/100-as DCC-idõknél és az 52/90-es DCC-idõknél is!!!! Leállitástól mérésig---> 2,05msec telik el!!!!
;
;ÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕÕ
;	CIMZÉS-MÓDOK alapján ez iródik be az Operativ/Decoder cimhelyekre:
;								OPERATIV-ADDR-HI/LO($3E/3F)		DECODER-ADDR-HI/LO($3C/3D)
;	cv29/bit5=0 és CV19=#00-->				00-11(dec17)				00-11				1-bájtos cimzés + no-consist
;	cv29/bit5=0 és CV19=#28-->				00-28						00-11				1-bájtos cimzés + van-consist	
;	cv29/bit5=1 és CV19=#00-->				CF-B1(dec4017)				CF-B1				2-bájtos cimzés + no-consist
;	cv29/bit5=1 és CV19=#28-->				00-28						CF-B1				2-bájtos cimzés + van-consist
;
ÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛ
ûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûû
;
D' ====>> ALÁBBIAK AZ Sr.2-bõl LETTEK IDEMÁSOLVA:'
D' =============================================='
d' 2015 július 27.-én bevezetésre került egy újfajta programrészlet a "FUNCTION-ONE" rutinban:'
d'----> Az EEPROMban csak a logikai bitek vannak a CV33...CV38 területen, de azok egymás között felcserélhetõek.'
d'----> Az új programrészlet a logikai bitek és a vett parancs CMD1-je alapján kódolja ki, majd kapcsolja be/ki a tényleges hardver-biteket!'
d'----> Szimulátorban sokoldalúan leellenõrizve: O.K.!!!!'
d'----> HARDVER-PRÓBA még hátravan!! =====>> ez is teljesen O.K.!!!!
;
d' TOVÁBBÁ: ugyanekkor a "calculate_target_mV"-rutinban bevezetésre kerültek az alábbiak:'
d'----> Egy ügyes felezéses keresés lett alkalmazva a "speed.256_tabla"-ból való kikeresés során a futásidõ csökkentése céljából!!
d'----> A ”call readEEPROM”-ok helyett „moviw”-vel RAM-ból olvassa a CV67…CV94 adatokat, ugyancsak a futásidõ csökkentése céljából!
d'		Ezek az adatok a „refresh_RAM”-rutinban lettek a RAM-ba áttöltve az EEPROM-ból.
d'----> HARDVER-PRÓBA is teljesen O.K.!!!!
;
;................................................................................
d' Az "FL+F1...F4/F5...F8/F9...F12" funkciók lekezelésekor az alábbiak történnek:'
;		-- Mindegyik össze van hasonlitva a "..._cmd"-jével (az _OLD-jával)!!
;		-- És "CONSISTra jött-e?" vizsgálat is van mindhárom csoportnál!!
;		-- Mindegyik LOGIKAI értékeket tartalmaz az EEPROMban a CV33...CV46 területen!!
;		-- Ezek a CV-k felcserélhetõek egymással, de szigorúan csak a saját csoportjukon belül!! A csoportok: (FL+F1...F4)/(F5...F8)/(F9...F12)
;
;		-- Már a SPEED-DIR rutinban is össze van hasonlitva az újonnan vett CMD1 a "spd_dir_cmd"-vel (az _OLD-jával)!!
;		-- FUNCTION-TWO rutin átkerült az 1. memória-lapra!!
;................................................................................
d' Az IRÁNYVÁLTÓ-RUTIN is jelentõsen megváltozott(szubrutinok lettek bevezetve), fõleg a vezetõfülke-világitás kezelése miatt !!'
d'----> A vezetõfülke-világitás be/ki alkalmazva lett a DIR-CHANGE-en kivül még a SPEED-DIR-ben, a NORMÁL-STOP-ban, és az EMERGENCY-STOP-ban is !
; 		De a fent emlitett vezetõfülke-világitás csak az MZ-1420-ban van, és az ER-20-ban is van!!!!
;
d' ========================================================================================================================================'
d' 2019 április 24.én hiba-megelõzési utómûveletek történtek az alábbiak szerint:' 
d' ===>> FONTOS: ebben a dekóderben már megoldott az FSR/INDF cseréje FSR0L/INDF0-ra!!!!
d' ===>> Ebben a dekóderben alkalmazva lett az "ELLENÕRZÖTT-EEPROM-ÍRÁS" programrészlet!!!!
d' ===>> A BOR-RESET(HI) engedélyezve lett!!	A lap-végekre RESET-utasítás került!!	Az oszcillátorok beindulása ellenõrizve lett(OSCSTAT)!!		
d'		 Mindezek után ez az új program ÚJRA LETT ÉGETVE!!!!!!!!	És utána ki is lett próbálva: O.K.!!
;
d' _________________________________________________________________________________________________________________________________________'
d' ========================================================================================================================================'
d' ÉS 2020 márciusában: AZ EDDIG LEÍRTAK ALKALMAZÁSRA KERÜLTEK EGY TT-méretû BR-56 GÕZÕSBEN(BerlinerBahn gyártmány) AZ ALÁBBIAK SZERINT:'
d' ===>> 3-pólusú motorja van. Analóg állapotban mérve: 5V/165mA-->épp hogy megy, 8V/190mA-->jól megy, kb közepesen.
;
d' ===>> bevezettem a BANK-nevek és CCPxCON-ok és CCPRxL-k általánosított(pl: motorPWMbank, lampPWMduty) jelölését!
d' ===>> az "INTx16_limit" nem literál többé, hanem bekerült a CV-k közé(CV116-ra), így a 16-szorosára növõ KI sebességhatára beállítható !!
d' ===>> és a "PROx16_limit" sem literál többé, hanem bekerült a CV-k közé(CV117-re), így a 16-szorosára növõ KP sebességhatára is beállítható !!
d' 	--> 	a sebesség határok értelemszerûen 0...28 között állíthatóak, ennél és ez alatt nõ 16-szorosra a KI/KP hatása. 
d' 	--> 	"0"-át beírva egyáltalán nincs 16-szoros hatás, míg 28-at vagy többet beírva a teljes sebességtartományban 16-szoros hatás érvényesül.
d'  -->  	és ebben a LOCO-ban ez jól is jött: 06. és 04.-re kellett állítani a 16-szoros határ sebességlépését az ugrásmentes mûködéshez!!!!
;
d' ===>> a CV50-nel nem sikerült eléggé levinni a sebességeket. Így aztán a RAM-ba töltéskor egy 1:1(1.sebesség) és 93:255(28.sebesség)...
d'		 ...között fokozatosan változó redukált "target_mV"-táblázatot töltünk ki a RAM-ba a "refresh_RAM" rutinban!!!!
d' ===>> és így a CV10 RAM-ba töltésekor is egy megfelelõen redukált érték töltõdik ki a "target_mV_CUTOFF_limit"-be!!!
d' ===>> végül: CV50=100/CV51=120/CV52=130, és a 28. és 15. sebesség belövése, majd CV116=06/CV117=04 beállítása után egyenletes a mozgás!!!!
d' ===>> 2.sebességgel elakadás/leállás/újraindulás nélkül át tudott menni a váltókon! 
;
d' ===>> 2020 március 16.-án: SIKERES VÉGSÕ PRÓBA!!!!!!!!'
d' --->> Miután 2db új lencsés-LED lett beépítve FÕlámpaként és ehhez 1k helyett 8k2 lett beforrasztva!
d' --->> Továbbá a túl fényes BL-LEDekhez is a 4k7 cserélve lett 22k-ra! A COAL-FIRE LEDhez is 8k2 került!
;
;
d' _________________________________________________________________________________________________________________________________________'
d' $$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$'
d' ****SOGLIOLA***SOGLIOLA***SOGLIOLA***SOGLIOLA***SOGLIOLA***SOGLIOLA***SOGLIOLA***SOGLIOLA***SOGLIOLA***SOGLIOLA***SOGLIOLA***SOGLIOLA****'
d' ========================================================================================================================================='
d' VÉGÜL-->2022.juniusában: a fentiek mind alkalmazva lettek ebben a H0-méretû HR-2784(SOGLIOLA) pályaudvari vontatóban az alábbiak szerint:'
;
d' ===>> 5-pólusú motorja van. Analóg állapotban mérve: 3,2V/14mA(lefogva:34mA)--> épp hogy megy, 6,0V/20mA-40mA*--> 4,5cm/sec-el megy,...
d'		 ...8,5V/20mA-50mA*--> 6,5cm/sec-el megy.	[*] jelentése: terhelve úgy hogy kézzel lassítva a kerekeket!
;
d' ==>> a kapcsolási rajz a TT-méretû BR-56 GÕZÕSbõl készült, de a világításnál eltérés van.
d' ==>> ez a program is a TT-méretû BR-56 GÕZÕS programjából indult, de jelentõsen megváltozott az egyéb helyekrõl bemásolt részletek által!
d' ==>> az "N@br-218dizel"-bõl nagyon sok-sok részlet lett átvéve, és közben össze lett hasonlítva az "N@bb-26000villany"-programjával is!
d' ==>> a "TT@br-130dizel"-bõl is elég sok lett átvéve(és szükség szerint módosítva), mint például néhány SHUTTLE-részlet is!
d' ==>> továbbá az "MZ-1420dizel"-bõl a teljes-értékû GYRA és DITCH részletek lettek itt alkalmazva, a SOFT-PWM-hez szükséges módosításokkal! 
d' ==>> a "1825-32M_44us_EMFctrl_CALCted-ABC-SHT-woMGN_MozVez_ER-20d__pro.asm" nevû kísérleti programból pedig a MÁGNES-NÉLKÜLI SHUTTLE...
d'		...bizonyos részletei lettek átvéve, majd ide igazítva!
;
d' ==>> a "MÁGNES-NÉLKÜLI SHUTTLE" itteni megoldása végülis 3 állandó-sebességû haladást tesz lehetõvé: 
d'		01...08 sebesség-parancs esetén 06.sebességet, 09...16 sebesség-parancs esetén 12.sebességet, 17...28 sbesség-parancs esetén 18.sebességet.
d'		Továbbá csak 3 shuttle-hossz tartományra van elõkészítve: 100cm(kipróbált)/ 328cm(nem-próbált) / 194cm(nem-próbált).
d'		Fenti sebességekhez és úthosszakhoz tartozó TELJES HALADÁSI IDÕK táblázata a CV130-tól CV159-ig tart!	Jelenleg még csak a 100cm-es OK.
;
d' ==>>	újként kerültek a programba olyan részletek, melyekben elraktározzuk az EEPROM-ba a mindenkori "spd.dir_cmd"-ot és az "FL.FX_cmd"-ot...
d'		...valamint az "effect_BITs"-bájtot, majd egy esetleges sín-kontaktus-hiba esetén GYORSAN(a 3 bejelentkezõ villantás nélkül) elõhívjuk,...
d'		...és az elõhívott értékekkel visszaállítjuk a hiba fellépése elõtti dekóder-állapotot!! Ez a CV49/4.bitjén engedélyezve van. 
;
d' ==>> szintén újként került a programba az "AUTO-DITCH-LIGHT", mely a CV49/3.bitjén engedélyezve van. Ez kikapcsolt EFFEKT-ek esetén a LOCO...
d'		...mozgásakor automatikusan DITCH-LIGHT-effektet jelenít meg, viszont ha megállt a LOCO, akkor kikapcsolja ezt az effektet!!
;
d' ===>> a CV50-nel nem sikerült eléggé levinni a sebességeket. Így aztán a RAM-ba töltéskor egy 1:1(1.sebesség) és 245:255(28.sebesség)...
d'		 ...között fokozatosan változó redukált "target_mV"-táblázatot töltünk ki a RAM-ba a "refresh_RAM" rutinban!!!!
d' ===>> és így a CV10 RAM-ba töltésekor is egy megfelelõen redukált érték töltõdik ki a "target_mV_CUTOFF_limit"-be(vagy MÉGSEM KELLETT)!!!
d' ===>> végül: CV50=080/CV51=100/CV52=120, és a 28. és 15. sebesség belövése, majd CV116=00/CV117=04 beállítása után egyenletes a mozgás!!!!
;
d' ===>> 2.sebességgel elakadás/leállás/újraindulás nélkül át tudott menni a váltókon!??!	Viszont a sín-közötti mágnesen 2-szer megakadozik!! 
;
d' ===>> 2022 október 14.-én: SIKERES VÉGSÕ PRÓBA A 28./15. SEBESSÉG BEÁLLÍTÁSÁVAL, VALAMINT A KONTAKT-HIBÁK SZIMULÁLÁSÁVAL IS!!!!!!!!'
;
;
d' ===>> 2023 karácsony elõtti próbák során kiderült: pl. a "H-START_személy__kék_2oszt" kocsit nem képes vontatni az elégtelen tapadás miatt!!'
d'		 Esetleges megoldásként --szürke ládáknak látszó-- kiegészítõ vörösréz-súlyok lettek hozzáragasztva--> talán valamit segít!!!!
d'		 Vagy a mozgatandó kocsikon az áramszedõ rugókon lazítani lehetne!!!!
;
;
;
D' ======>>>> AZ ALÁBBI KÉPLETEKET ALKALMAZVA A "LIMIT-TÁBLÁZATOK" ELÉGGÉ JÓ MEGKÖZELÍTÉSSEL KITÖLTHETÕEK:
;
;--> pillanatnyi sebesség a gyorsulás/lassulás alatt:
;		Vi = (target_mV_fromRAM__@step_cntr.256) * (8 / 245)	[cm/sec]			245--> a redukciós ráta a CV114-ben!
;
;--> az egy lépés alatt megtett út ekkor:
;		Si = (Vi * 4msec * acce.deceTIMER_@SH) / 1000	[cm]						1000--> msec/sec váltószáma!
;
;--> a gyorsulás/lassulás alatt megtett teljes út:
;																	to (step_cntr.256 = new_speed.256)
;		Sacce.dece = [(4 * acce.deceTIMER_@SH) / 1000] * (8 / 245) *  SZUMMA 	(target_mV_fromRAM__@step_cntr.256)		[cm]
;																	from (step_cntr.256 = 1)
;
;--> a gyorsulás/lassulás ideje:
;		Tacce.dece = 4msec * acce.deceTIMER_@SH * new_speed.256		[msec]
;
;--> az egyenletes sebességû út hossza:
;		Segyenletes = TELJES-SHUTTLE-ÚT - (2 * Sacce.dece)		[cm]
;
;--> az egyenletes sebességû út ideje:
;		Tegyenletes = Segyenletes / [target_mV_fromRAM__@Vegyenletes * (8 / 245)]		[sec]
;
;==> az egyenletes sebességû út idejének számítása itt a programban:
;		Tegyenletes = TOTÁL-IDÕ_aTÁBLÁBÓL - (2 * Tacce.dece_inSEC)		[sec]
;
;::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
;
;==> a "SZUMMA 	(target_mV_fromRAM__@step_cntr.256)" értékei a 01 ... 28 sebességlépések esetén a RAM-ban lévõ "redukált_mV"-okkal számítva:
;
;		01.-->#00-18	02.-->#00-48	03.-->#00-B0	04.-->#01-28	05.-->#01-B4	06.-->#02-94	07.-->#03-B3	08.-->#04-FB
;		09.-->#06-72	10.-->#08-6A	11.-->#0A-A1	12.-->#0D-05	13.-->#10-14	14.-->#13-23	15.-->#16-B4	16.-->#1B-1E
;		17.-->#1F-17	18.-->#24-21	19.-->#2A-3B	20.-->#2F-C7	21.-->#36-9B	22.-->#3E-0A	23.-->#45-79	24.-->#4E-73
;		25.-->#57-58	26.-->#61-0C	27.-->#6C-99	28.-->#78-15
;
;::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
d'		Ha esetleg újra-programozni kéne(pl. tovább-fejlesztés céljából):'
d'		---> ELÕRE-irány: JOBB oldalt van a GRAETZ.
d'		---> a NYÁKon felül a Q6/1.+4. lábakon van a PIC/7.==DAT pontja.
d'		---> a NYÁKon felül a Q7/1.+4. lábakon van a PIC/6.==CLK pontja.
d'		---> a GND a "K-E2" GRAETZ-en van felül.
d'		---> a +5V alul-elöl a GRAETZ+KONDI alatt elérhetõ.
d'		---> a Vpp alul-jobbra az R12-n érhetõ el.
;
;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;	MOST pedig igy áll a program-memória foglaltsága: 0000...00D7, 0100...07AD, 0800...0DCC,	táblák: 0F00...0FFF	
;
;
ÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛÛ
ûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûûû
;==========================================================================
;----- Register Files -----------------------------------------------------
;-----Bank0------------------
INDF0            EQU  H'0000'
INDF1            EQU  H'0001'
PCL              EQU  H'0002'
STATUS           EQU  H'0003'
FSR0             EQU  H'0004'
FSR0L            EQU  H'0004'
FSR0H            EQU  H'0005'
FSR1             EQU  H'0006'
FSR1L            EQU  H'0006'
FSR1H            EQU  H'0007'
BSR              EQU  H'0008'
WREG             EQU  H'0009'
PCLATH           EQU  H'000A'
INTCON           EQU  H'000B'
PORTA            EQU  H'000C'
PIR1             EQU  H'0011'
PIR2             EQU  H'0012'
TMR0             EQU  H'0015'
TMR1             EQU  H'0016'
TMR1L            EQU  H'0016'
TMR1H            EQU  H'0017'
T1CON            EQU  H'0018'
T1GCON           EQU  H'0019'
TMR2             EQU  H'001A'
PR2              EQU  H'001B'
T2CON            EQU  H'001C'
CPSCON0          EQU  H'001E'
CPSCON1          EQU  H'001F'
;-----Bank1------------------
TRISA            EQU  H'008C'
PIE1             EQU  H'0091'
PIE2             EQU  H'0092'
OPTION_REG       EQU  H'0095'
PCON             EQU  H'0096'
WDTCON           EQU  H'0097'
OSCTUNE          EQU  H'0098'
OSCCON           EQU  H'0099'
OSCSTAT          EQU  H'009A'
ADRES            EQU  H'009B'
ADRESL           EQU  H'009B'
ADRESH           EQU  H'009C'
ADCON0           EQU  H'009D'
ADCON1           EQU  H'009E'
;-----Bank2------------------
LATA             EQU  H'010C'
CM1CON0          EQU  H'0111'
CM1CON1          EQU  H'0112'
CMOUT            EQU  H'0115'
BORCON           EQU  H'0116'
FVRCON           EQU  H'0117'
DACCON0          EQU  H'0118'
DACCON1          EQU  H'0119'
SRCON0           EQU  H'011A'
SRCON1           EQU  H'011B'
APFCON           EQU  H'011D'
APFCON0          EQU  H'011D'
;-----Bank3------------------
ANSELA           EQU  H'018C'
EEADR            EQU  H'0191'
EEADRL           EQU  H'0191'
EEADRH           EQU  H'0192'
EEDAT            EQU  H'0193'
EEDATL           EQU  H'0193'
EEDATH           EQU  H'0194'
EECON1           EQU  H'0195'
EECON2           EQU  H'0196'
VREGCON          EQU  H'0197'
RCREG            EQU  H'0199'
TXREG            EQU  H'019A'
SPBRG            EQU  H'019B'
SPBRGL           EQU  H'019B'
SPBRGH           EQU  H'019C'
RCSTA            EQU  H'019D'
TXSTA            EQU  H'019E'
BAUDCON          EQU  H'019F'
;-----Bank4------------------
WPUA             EQU  H'020C'
SSP1BUF          EQU  H'0211'
SSPBUF           EQU  H'0211'
SSP1ADD          EQU  H'0212'
SSPADD           EQU  H'0212'
SSP1MSK          EQU  H'0213'
SSPMSK           EQU  H'0213'
SSP1STAT         EQU  H'0214'
SSPSTAT          EQU  H'0214'
SSP1CON1         EQU  H'0215'
SSPCON           EQU  H'0215'
SSPCON1          EQU  H'0215'
SSP1CON2         EQU  H'0216'
SSPCON2          EQU  H'0216'
SSP1CON3         EQU  H'0217'
SSPCON3          EQU  H'0217'
;-----Bank5------------------
CCPR1L           EQU  H'0291'
CCPR1H           EQU  H'0292'
CCP1CON          EQU  H'0293'
PWM1CON          EQU  H'0294'
CCP1AS           EQU  H'0295'
ECCP1AS          EQU  H'0295'
PSTR1CON         EQU  H'0296'
;-----Bank7------------------
IOCAP            EQU  H'0391'
IOCAN            EQU  H'0392'
IOCAF            EQU  H'0393'
CLKRCON          EQU  H'039A'
MDCON            EQU  H'039C'
MDSRC            EQU  H'039D'
MDCARL           EQU  H'039E'
MDCARH           EQU  H'039F'
;-----Bank31------------------
STATUS_SHAD      EQU  H'0FE4'
WREG_SHAD        EQU  H'0FE5'
BSR_SHAD         EQU  H'0FE6'
PCLATH_SHAD      EQU  H'0FE7'
FSR0L_SHAD       EQU  H'0FE8'
FSR0H_SHAD       EQU  H'0FE9'
FSR1L_SHAD       EQU  H'0FEA'
FSR1H_SHAD       EQU  H'0FEB'
STKPTR           EQU  H'0FED'
TOSL             EQU  H'0FEE'
TOSH             EQU  H'0FEF'
;----- INTCON Bits -----------------------------------------------------
IOCIF            EQU  H'0000'
INTF             EQU  H'0001'
TMR0IF           EQU  H'0002'
T0IF             EQU  H'0002'
IOCIE            EQU  H'0003'
INTE             EQU  H'0004'
TMR0IE           EQU  H'0005'
T0IE             EQU  H'0005'
PEIE             EQU  H'0006'
GIE              EQU  H'0007'
;----- PIR1 Bits -----------------------------------------------------
TMR1IF           EQU  H'0000'
TMR2IF           EQU  H'0001'
CCP1IF           EQU  H'0002'
SSP1IF           EQU  H'0003'
TXIF             EQU  H'0004'
RCIF             EQU  H'0005'
ADIF             EQU  H'0006'
TMR1GIF          EQU  H'0007'
;----- PIR2 Bits -----------------------------------------------------
BCL1IF           EQU  H'0003'
EEIF             EQU  H'0004'
C1IF             EQU  H'0005'
OSFIF            EQU  H'0007'
;----- ADCON0 Bits -----------------------------------------------------
ADON             EQU  H'0000'
GO_NOT_DONE      EQU  H'0001'
ADGO             EQU  H'0001'
GO               EQU  H'0001'
CHS0             EQU  H'0002'
CHS1             EQU  H'0003'
CHS2             EQU  H'0004'
CHS3             EQU  H'0005'
CHS4             EQU  H'0006'
;----- ADCON1 Bits -----------------------------------------------------
ADPREF0          EQU  H'0000'
ADPREF1          EQU  H'0001'
ADCS0            EQU  H'0004'
ADCS1            EQU  H'0005'
ADCS2            EQU  H'0006'
ADFM             EQU  H'0007'
;----- CCP1CON Bits -----------------------------------------------------
CCP1M0           EQU  H'0000'
CCP1M1           EQU  H'0001'
CCP1M2           EQU  H'0002'
CCP1M3           EQU  H'0003'
DC1B0            EQU  H'0004'
DC1B1            EQU  H'0005'
P1M0             EQU  H'0006'
P1M1             EQU  H'0007'
;----- PSTR1CON Bits -----------------------------------------------------
STR1A            EQU  H'0000'
STR1B            EQU  H'0001'
STR1SYNC         EQU  H'0004'
;----- CM1CON0 Bits -----------------------------------------------------
C1SYNC           EQU  H'0000'
C1HYS            EQU  H'0001'
C1SP             EQU  H'0002'
C1POL            EQU  H'0004'
C1OE             EQU  H'0005'
C1OUT            EQU  H'0006'
C1ON             EQU  H'0007'
;----- CM1CON1 Bits -----------------------------------------------------
C1NCH            EQU  H'0000'
C1NCH0           EQU  H'0000'
C1PCH0           EQU  H'0004'
C1PCH1           EQU  H'0005'
C1INTN           EQU  H'0006'
C1INTP           EQU  H'0007'
;----- APFCON Bits -----------------------------------------------------
CCP1SEL          EQU  H'0000'
P1BSEL           EQU  H'0001'
TXCKSEL          EQU  H'0002'
T1GSEL           EQU  H'0003'
SSSEL            EQU  H'0005'
SS1SEL           EQU  H'0005'
SDOSEL           EQU  H'0006'
SDO1SEL          EQU  H'0006'
RXDTSEL          EQU  H'0007'
;
ÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐÐd


;SZUMMA-számítása:
		nop
		movlw	.01			; .01	vagy	.17
		movwf	new_speed		; sebesség-lépés számlálója.
		movlw	00A0		; induló lerakási cím.
	banksel EECON1			; 3.bank
		movwf	EEADRL
	banksel	INDF
;::::::::::::::::::::::::::::::::
újabb_sebesség.lépés
		clrf	mV_summa_MSB
		clrf	mV_summa_LSB
		movlw	HIGH(speed.256_tabla)	; ==#0F--> mivel a táblázat most a $0FD0 címen van a program-memóriában.
		movwf	FSR1H			; muszáj itt feltölteni, mert a "target_mV_from_speed_tabla" is az FSR1H/L-et használja!!!!
		movfw	new_speed
		addlw	LOW(speed.256_tabla)
		movwf	FSR1L			
		moviw	0[INDF1]		; ...és kiolvassuk az adott sebességlépéshez(1...28) tartozó 256-ra normalizált értéket(5...255).
		movwf	new_speed.256
		movwf	step_cntr.256	; SZUMMA-számláló.
;................................		
summary_of_target_mV
		call	target_mV_from_speed_tabla	; az aktuális "step_cntr.256"-hoz tartotó "target_mV" számítása(W-be is)!	A RAM-ból veszi!!
		addwf	mV_summa_LSB,f	; az aktuálisan kiszámított RAM-béli "target_mV"-okat ide összegezzük!
		btfsc	CARY
		incf	mV_summa_MSB,f	; és ide is!
		decfsz	step_cntr.256,f	; eggyel csökkentjük a következõ "target_mV"-számításához: ha ==00, akkor már vége van az összegzésnek.
		goto	summary_of_target_mV
;................................
		movfw	mV_summa_MSB
		call	eedatwrite		; elõzõleg az EEADRL-ba már beirtuk az irandó cimet! W-ben az irandó adat van!
		movfw	mV_summa_LSB
		call	eedatwrite		; írás után az EEADRL mindíg eggyel tovább lépik.
		incf	new_speed,f		; a következõ sebességlépéssel(1...28) folytatjuk az összegzést.
		movfw	new_speed
		sublw	.16				; W= lit-w= (16 - new_speed)	vagy	(28 - new_speed)
		btfsc	CARY			; vége az összegzéseknek, ha: new_speed==.17 vagy .29 lett!
		goto	újabb_sebesség.lépés
;::::::::::::::::::::::::::::::::
		nop






	