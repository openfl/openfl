package openfl.globalization._internal;

#if !flash
import openfl.system.Capabilities;

/**
	What the formatters know of each locale. In a browser that is what its
	`Intl` object says. Elsewhere it is the tables below, which were read from
	AIR 32 on Windows.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:noCompletion class LocaleData
{
	/**
		The locale used if the user's own cannot be told.
	**/
	public static inline var FALLBACK:String = "en-US";

	/**
		Each language and what follows it in the names of its locales, with `.`
		for the language alone.
	**/
	private static var NAMES:String = "aa DJ ER ET|af NA ZA|agq . CM|ak GH|am ET|ar 001 AE BH DJ DZ EG ER IL IQ JO KM KW LB LY MA MR OM PS QA SA SD SO SS SY TD TN YE|arn CL|as IN|asa . TZ|"
		+ "ast ES|az Cyrl-AZ Latn-AZ|ba RU|bas . CM|be BY|bem . ZM|bez . TZ|bg BG|bin . NG|bm . Latn Latn-ML|bn BD IN|bo CN IN|br FR|brx . IN|bs Cyrl-BA Latn-BA|"
		+ "byn . ER|ca AD ES ES-VALENCIA FR IT|ccp . Cakm Cakm-BD Cakm-IN|ce RU|ceb Latn-PH|cgg . UG|chr . Cher Cher-US|co FR|cs CZ|cu . RU|cy GB|da DK GL|"
		+ "dav . KE|de AT BE CH DE IT LI LU|dje . NE|dsb DE|dua . CM|dv MV|dyo . SN|dz BT|ebu . KE|ee GH TG|el CY GR|"
		+ "en 001 029 150 AE AG AI AS AT AU BB BE BI BM BS BW BZ CA CC CH CK CM CX CY DE DK DM ER FI FJ FK FM GB GD GG GH GI GM GU GY HK ID IE IL IM IN IO JE JM KE KI KN KY LC LR LS MG MH MO MP MS MT MU MW MY NA NF NG NL NR NU NZ PG PH PK PN PR PW RW SB SC SD SE SG SH SI SL SS SX SZ TC TK TO TT TV TZ UG UM US VC VG VI VU WS ZA ZM ZW|"
		+ "eo . 001|es 419 AR BO BR BZ CL CO CR CU DO EC ES GQ GT HN MX NI PA PE PH PR PY SV US UY VE|et EE|eu ES|ewo . CM|fa IR|"
		+ "ff . Latn Latn-BF Latn-CM Latn-GH Latn-GM Latn-GN Latn-GW Latn-LR Latn-MR Latn-NE Latn-NG Latn-SL Latn-SN|fi FI|fil PH|fo DK FO|"
		+ "fr 029 BE BF BI BJ BL CA CD CF CG CH CI CM DJ DZ FR GA GF GN GP GQ HT KM LU MA MC MF MG ML MQ MR MU NC NE PF PM RE RW SC SN SY TD TG TN VU WF YT|"
		+ "fur IT|fy NL|ga IE|gd GB|gl ES|gn PY|gsw CH FR LI|gu IN|guz . KE|gv IM|ha Latn-GH Latn-NE Latn-NG|haw US|he IL|hi IN|hr BA HR|hsb DE|hu HU|hy AM|"
		+ "ia . 001|ibb . NG|id ID|ig NG|ii CN|is IS|it CH IT SM VA|iu Cans-CA Latn-CA|ja JP|jgo . CM|jmc . TZ|jv Java-ID Latn-ID|ka GE|kab . DZ|kam KE|kde . TZ|"
		+ "kea . CV|khq . ML|ki . KE|kk KZ|kkj . CM|kl GL|kln . KE|km KH|kn IN|ko KP KR|kok IN|kr . Latn Latn-NG|ks Arab-IN Deva-IN|ksb . TZ|ksf . CM|ksh . DE|"
		+ "ku Arab-IQ Arab-IR|kw GB|ky KG|la . 001|lag . TZ|lb LU|lg . UG|lkt . US|ln AO CD CF CG|lo LA|lrc . IQ IR|lt LT|lu . CD|luo . KE|luy . KE|lv LV|"
		+ "mas . KE TZ|mer . KE|mfe . MU|mg MG|mgh . MZ|mgo . CM|mi NZ|mk MK|ml IN|mn MN Mong-CN Mong-MN|mni . IN|moh CA|mr IN|ms BN MY SG|mt MT|mua . CM|my MM|"
		+ "mzn . IR|naq . NA|nb NO SJ|nd ZW|nds DE NL|ne IN NP|nl AW BE BQ CW NL SR SX|nmg . CM|nn NO|nnh . CM|no .|nqo . GN|nr ZA|nso ZA|nus . SS|nyn . UG|"
		+ "oc FR|om ET KE|or IN|os GE RU|pa Arab-PK IN|pap . 029|pl PL|prg . 001|prs AF|ps AF PK|pt AO BR CH CV GQ GW LU MO MZ PT ST TL|quc . Latn Latn-GT|"
		+ "quz BO EC PE|rm CH|rn BI|ro MD RO|rof . TZ|ru BY KG KZ MD RU UA|rw RW|rwk . TZ|sa IN|sah RU|saq . KE|sbp . TZ|sd . Arab-PK Deva-IN|se FI NO SE|"
		+ "seh . MZ|ses . ML|sg CF|shi . Latn Latn-MA Tfng Tfng-MA|si LK|sk SK|sl SI|sma NO SE|smj NO SE|smn FI|sms FI|sn Latn-ZW|so DJ ET KE SO|sq AL MK XK|"
		+ "sr Cyrl-BA Cyrl-ME Cyrl-RS Cyrl-XK Latn-BA Latn-ME Latn-RS Latn-XK|ss SZ ZA|ssy . ER|st LS ZA|sv AX FI SE|sw CD KE TZ UG|syr SY|ta IN LK MY SG|te IN|"
		+ "teo . KE UG|tg Cyrl-TJ|th TH|ti ER ET|tig ER|tk TM|tn BW ZA|to TO|tr CY TR|ts ZA|tt RU|twq . NE|tzm Arab Arab-MA Latn-DZ Latn-MA Tfng Tfng-MA|ug CN|"
		+ "uk UA|ur IN PK|uz Arab-AF Cyrl-UZ Latn-UZ|vai . Latn Latn-LR Vaii Vaii-LR|ve ZA|vi VN|vo . 001|vun . TZ|wae . CH|wal ET|wo SN|xh ZA|xog . UG|yav . CM|"
		+ "yi . 001|yo BJ NG|zgh . Tfng Tfng-MA|zh CN Hans-HK Hans-MO HK MO SG TW|zu ZA";

	/**
		Each script and the languages that are written in it, with the region
		each language is most likely from.
	**/
	private static var LIKELY:String = "Latn aaET afZA akGH ayBO azAZ biVU brFR bsBA caES chGU coFR csCZ cyGB daDK deDE eeGH enUS eo esES etEE euES fiFI fjFJ foFO frFR fyNL gaIE gdGB glES "
		+ "gnPY gvIM haNG hoPG hrHR htHT huHU idID igNG inID isIS itIT jvID klGL kwGB laVA lbLU lnCD ltLT lvLV mgMG mhMH miNZ moMD msMY mtMT naNR nbNO ndZW nlNL "
		+ "nnNO noNO nrZA nyMW ocFR omET plPL ptBR quPE rmCH rnBI roRO rwRW seNO sgCF skSK slSI smWS snZW soSO sqAL ssZA stZA suID svSE swTZ tkTM tlPH tnZA toTO "
		+ "trTR tsZA twGH tyPF veZA viVN woSN xhZA yoNG zuZA arnCL astES cebPH chkFM cpe dsbDE efiNG filPH frrDE frsDE furIT gaaGH gilKI gswFR hawUS hilPH hsbDE "
		+ "iloPH kajNG kamKE khaIN kosFM kpeLR mdhPH menSL mohCA ndsDE niuNU nsoZA pagPH papAN pauPW ponFM qutGT quzBO sidET smaNO smjNO smnFI smsFI son temSL "
		+ "tetTL tklTK tmhNG tpiPG trvTW tsgPH tvlTV tzmDZ uliFM warPH yapFM|Cyrl abGE avRU baRU beBY bgBG ceRU kkKZ kyKG mkMK mnMN osGE ruRU srRS tgTJ ttRU "
		+ "ukUA uzUZ adyRU inhRU kbdRU koiRU kpvRU krcRU kumRU lbeRU lezRU mdfRU myvRU sahRU tyvRU udmRU|Ethi amET tiET tigER walET|Arab arSA faIR ksIN kuIQ "
		+ "psAF sdIN ugCN urPK lahPK prsAF swbKM|Beng asIN bnBD satIN|Tibt boCN dzBT|Thaa dvMV|Grek elGR|Gujr guIN|Hebr heIL iwIL yi|Deva hiIN mrIN neNP saIN "
		+ "kokIN maiIN|Armn hyAM|Yiii iiCN|Cans iuCA crkCA cwdCA|Jpan jaJP|Geor kaGE|Khmr kmKH|Knda knIN|Kore koKR|Laoo loLA|Mlym mlIN|Mymr myMM|Orya orIN|Guru "
		+ "paIN|Sinh siLK|Taml taIN|Telu teIN|Thai thTH ttsTH|Hans zaCN zhCN|Nkoo nqo|Syrc syrSY|Blis zbl";

	#if (js && html5)
	/**
		Each currency and the regions that use it, since `Intl` does not say.
	**/
	private static var REGIONS:String = "AED AE|AFN AF|ALL AL|AMD AM|ANG CW SX|AOA AO|ARS AR|AUD AU CC CX KI NF NR TV|AWG AW|AZN AZ|BAM BA|BBD BB|BDT BD|BGN BG|BHD BH|BIF BI|BMD BM|BND BN|"
		+ "BOB BO|BRL BR|BSD BS|BTN BT|BWP BW|BYN BY|BZD BZ|CAD CA|CDF CD|CHF CH LI|CLP CL|CNY CN|COP CO|CRC CR|CUP CU|CVE CV|CZK CZ|DJF DJ|DKK DK FO GL|DOP DO|"
		+ "DZD DZ|EGP EG|ERN ER|ETB ET|EUR AD AT AX BE BL CY DE EE ES FI FR GF GP GR HR IE IT LT LU LV MC ME MF MQ MT NL PM PT RE SI SK SM VA XK YT|FJD FJ|"
		+ "FKP FK|GBP GB GG IM JE|GEL GE|GHS GH|GIP GI|GMD GM|GNF GN|GTQ GT|GYD GY|HKD HK|HNL HN|HTG HT|HUF HU|IDR ID|ILS IL PS|INR IN|IQD IQ|IRR IR|ISK IS|"
		+ "JMD JM|JOD JO|JPY JP|KES KE|KGS KG|KHR KH|KMF KM|KPW KP|KRW KR|KWD KW|KYD KY|KZT KZ|LAK LA|LBP LB|LKR LK|LRD LR|LYD LY|MAD MA|MDL MD|MGA MG|MKD MK|"
		+ "MMK MM|MNT MN|MOP MO|MRU MR|MUR MU|MVR MV|MWK MW|MXN MX|MYR MY|MZN MZ|NAD NA|NGN NG|NIO NI|NOK NO SJ|NPR NP|NZD CK NU NZ PN TK|OMR OM|PAB PA|PEN PE|"
		+ "PGK PG|PHP PH|PKR PK|PLN PL|PYG PY|QAR QA|RON RO|RSD RS|RUB RU|RWF RW|SAR SA|SBD SB|SCR SC|SDG SD|SEK SE|SGD SG|SHP SH|SLL SL|SOS SO|SRD SR|SSP SS|"
		+ "STN ST|SYP SY|SZL SZ|THB TH|TJS TJ|TMT TM|TND TN|TOP TO|TRY TR|TTD TT|TWD TW|TZS TZ|UAH UA|UGX UG|"
		+ "USD AS BQ EC FM GU IO MH MP PR PW SV TC TL UM US VG VI ZW|UYU UY|UZS UZ|VES VE|VND VN|VUV VU|WST WS|XAF CF CG CM GA GQ TD|"
		+ "XCD 029 AG AI DM GD KN LC MS VC|XDR 001 150 419|XOF BF BJ CI GW ML NE SN TG|XPF NC PF WF|YER YE|ZAR LS ZA|ZMW ZM";
	#else
	/**
		Four characters for each of the names: its place in `NUMBERS`, its
		place in `CURRENCIES` and two for its place in `SYMBOLS`.
	**/
	private static var DATA:String = "000W000D000N180X180816011601000O001L3307341M341N330W041O341P330D330Y340s341Q330t341R341S041T041UD51V341W330Y341X341Y331Z330u330Z341a3301041b341c251d4B"
		+ "04040604062200110v220v110E11011101110w000h000h07060706111e0E090E09000200020002EG0a4B040L0P030411004J044J04220x220i000D000D220022002200220022004G0a4G0a"
		+ "4G0a4G04040E000b000A000A0005000500051100111f110E110E000F220Q220Q00030003150022006M0B220022006W0B22005C025C022200110111010X1g11021102FN1h00030003000O00"
		+ "02220022000007000y0407001i000G000G00052500000H001j2200000j001k001l000z000-000R000H6M0B000L0001000H00002200220Q000G000D1100001m001n000I000F000G000F000O"
		+ "001o000+0005001p0010290k0000000Y000F4B04000I000F001q0003000H000G001r000G000J0008000l0005000m0005000G0000000c001s000n000X000H00092A00000H000L000L001t00"
		+ "0b000M000L0005000I000o001u0011001v110S000d001w2Y000012000Z000p0013000I000L0014001x000H0006000A00050K05000G000I00050015001y1808000h000I1D071D070007251z"
		+ "291-0016000-2H1+2520182100220K232H0522002901000e00240025002600270317220b00052A1800050K0525282H291100220011011101GZ2A110f110f11021101110O110+1119110211"
		+ "0J111A110211091112110f1100000b220Q222B110y22001102110j110211001a0R110T110111011b0B11021101110W110g110011011100111911001101112C110t2200222D11001100110l"
		+ "11021100111A110c110q1102110q11001100110o11111102112E11011102112F1115110q110025002c000000000F220022186O0B11006O0B4P0400030003000F030O0302030900050d0Y4P"
		+ "04220i22002200112G042H250725070E090E09292I00090F0P222J6M0B220022002200000R000R002K2501250100060006290k290k111B160g160g0003000600061Q0r1Q0r5C025C020003"
		+ "0003111C250125012e0Q00030003H72L0P04002M002N4B040E090E090E09IJ044B040706070611011101110011003F0s330U000F111D00070007030603061100070A070A03050305221E22"
		+ "0T220122012H2O730U732P730U11002I0T2I0T070307030F030F031100000300030006000300035R0c5R0c030l250V250V03010301000L222Q4004031F9L0P9L1F00040004000R4f04252R"
		+ "000n000d000029012901J42S730U730U000X000X1D0K1D0K000522002200K304032T2A2U2A002A052A0p2A002A2V2A0p11011101110K250125011D0KAT1GAT1G18085R08000Z000Z000A00"
		+ "0A1100000N00034B041D1B1D0EL30M4B0400050005112W11071107Mg2X821H820M111E2516110B1Q0r110111021100110m110V1100112Y110I000e000e000e2h2Z2A050i176O0B2I0j221I"
		+ "222a00060006110w111D111C111I110E111J250o070607064B04110E0003000307060706B30MB30M00041100110K120S2I0V2I0V5C025C022H01160C160C160C160C160C002b110022001U"
		+ "0K120S1U0K120S110011000005000W000N0003000u112c112d1100220x2200222e2200220i2200222f220018131808000D000D1808180811001100110S250T03030306030A042g4B044J2h"
		+ "030n030d4N04000A0003000A112i002j000D000N000D162k5S0z5S0803142900292l1D08110E5C025C02110C110C110g110C111K111K0F0P111J7N04030M821H112m112n000J000J000J00"
		+ "0J000J1808222o0307030700060006CV0BCV0B6j0N110f5S08040A040A110111010307030700020009160C160C160C0F0P0010000m0K2p002q000d002r0008";

	private static inline var DATA_DIGITS:String = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-+";

	/**
		The decimal separator, grouping separator, grouping pattern, format of
		a negative number, digits type and number of fractional digits.
	**/
	private static var NUMBERS:String = "._,_3;*_1_48_2|,_\u00A0_3;*_1_48_2|,_._3;*_1_48_2|._,_3;*_1_1632_2|._,_3;2;*_1_48_2|._\u00A0_3;*_1_48_2|._\u2019_3;*_1_48_2|._,_3;*_1_1776_2|"
		+ ",_._3;*_1_1776_2|._,_3_1_48_2|._,_3;*_3_1984_3|._,_3;*_3_1776_2|,_\u2019_3;*_1_48_2|,_._3;*_1_1632_2|._,_3;2;*_1_2534_2|._,_3;2;*_1_3872_2|"
		+ "/_,_3;*_3_1776_2|._,_3;*_2_6112_2|._,_3;2;*_1_1776_2|._,_3;*_1_4160_2|._,_3;*_1_2406_2|._,_3;*_2_1776_2|,_._3;*_3_1632_2";

	/**
		The decimal separator, grouping separator, grouping pattern, format of
		a negative amount and format of a positive one.
	**/
	private static var CURRENCIES:String = "._,_3;*_1_0|,_\u00A0_3;*_8_3|,_._3;*_8_3|._,_3;*_9_2|._,_3;*_8_3|,_._3;*_9_2|,_\u00A0_3;*_5_1|._,_3;*_5_1|,_\u00A0_3;*_1_0|,_._3;*_1_0|,_._3;*_12_2|"
		+ "._,_3;2;*_12_2|._\u00A0_3;*_5_1|,_\u00A0_3;*_9_2|._,_3;*_1_2|._,_3;*_2_0|._,_3;2;*_5_1|,_._3;*_2_0|,_._3;*_5_1|._,_3;2;*_9_2|._,_3;*_0_0|._,_3_2_0|"
		+ "._\u2019_3;*_2_2|._,_3;2;*_1_0|._\u2019_3;*_8_3|._,_3;2;*_12_0|$_\u00A0_3;*_8_3|._\u00A0_3;*_9_2|._\u00A0_3;*_1_0|._,_3;*_13_2|,_\u00A0_3;*_12_2|"
		+ ",_\u2019_3;*_9_2|._\u2019_3;*_9_2|._,_3;*_10_3|,_._3;*_15_3|/_,_3;*_6_1|,_\u00A0_3;*_15_3|._\u00A0_3;*_8_3|,_._3;*_11_2|._,_3;*_2_2|,_._3_12_0|"
		+ "`_,_3;2;*_12_0|._,_3;*_3_0|,_._3;*_14_2|._,_3;*_12_2|._\u2019_3;*_1_0";

	/**
		The ISO code of a currency, its number of fractional digits and its
		symbol.
	**/
	private static var SYMBOLS:String = "EUR2\u20AC|XAF0FCFA|XOF0CFA|KES2Ksh|INR2\u20B9|USD2$|TZS2TSh|XDR2XDR|ZAR2R|NGN2\u20A6|UGX0USh|CHF2CHF|MAD2MAD|ERN2Nfk|RUB2\u20BD|GBP2\u00A3|XCD2$|"
		+ "AUD2$|USD2US$|LRD2$|NOK2kr|NZD2$|PKR2Rs|ETB2Br|GHS2GH\u20B5|CNY2\u00A5|DKK2kr.|CAD2$|SEK2kr|CDF2FC|IRR0IRR|MZN2MTn|DJF0Fdj|NAD2$|ILS2\u20AA|"
		+ "SSP2\u00A3|BDT2\u09F3|PHP2\u20B1|MUR2Rs|SGD2$|GTQ2Q|XOF2CFA|DZD2DA|ZMW2K|BAM2KM|BIF0FBu|IDR0Rp|MGA0Ar|MOP2MOP$|MYR2RM|RWF0RF|ANG2NAf.|XPF0FCFP|"
		+ "CVE2\u200B|IQD2\u062F.\u0639.\u200F|KMF0CF|SOS0S|AZN2\u20BC|BYN2Br|BAM2\u041A\u041C|XCD2EC$|BWP2P|BZD2$|GMD2D|HKD2$|SCR2SR|SLL0Le|SZL2E|TOP2T$|VUV0VT|"
		+ "BRL2R$|PEN2S/|PYG0\u20B2|GNF0FG|MRU2UM|GEL2\u20BE|KZT2\u20B8|KGS2\u0441\u043E\u043C|AOA2Kz|MNT2\u20AE|GNF2\u07D6\u07D5.|AFN0\u060B|MDL2L|UAH2\u20B4|"
		+ "MAD2\u2D37\u2D54|ETB2\u1265\u122D|AED2\u062F.\u0625.\u200F|BHD3\u062F.\u0628.\u200F|DZD2\u062F.\u062C.\u200F|EGP2\u062C.\u0645.\u200F|"
		+ "JOD3\u062F.\u0627.\u200F|KWD3\u062F.\u0643.\u200F|LBP2\u0644.\u0644.\u200F|LYD3\u062F.\u0644.\u200F|MAD2\u062F.\u0645.\u200F|MRU2\u0623.\u0645.|"
		+ "OMR3\u0631.\u0639.\u200F|QAR2\u0631.\u0642.\u200F|SAR2\u0631.\u0633.\u200F|SDG2\u062C.\u0633.|SYP2\u0644.\u0633.\u200F|TND3\u062F.\u062A.\u200F|"
		+ "YER2\u0631.\u064A.\u200F|CLP2$|BGN2\u043B\u0432.|CZK2K\u010D|MVR2\u0783.|BTN2Nu.|AED2AED|BBD2$|BMD2$|BSD2$|FJD2$|FKP2\u00A3|GIP2\u00A3|GYD2$|JMD2$|"
		+ "KYD2$|MWK2MK|PGK2K|SBD2$|SDG2SDG|SHP2\u00A3|TTD2$|WST2WS$|ARS2$|BOB2Bs|CLP0$|COP2$|CRC2\u20A1|CUP2$|DOP2$|HNL2L|MXN2$|NIO2C$|PAB2B/.|UYU2$|VES2Bs.S|"
		+ "IRR2\u0631\u064A\u0627\u0644|DKK2kr|HTG2G|MAD2DH|SYP0LS|TND3DT|HUF2Ft|AMD2\u058F|IDR2Rp|ISK0kr|JPY0\u00A5|KHR2\u17DB|KPW0\u20A9|KRW0\u20A9|LAK0\u20AD|"
		+ "IQD0\u062F.\u0639.\u200F|MKD2\u0434\u0435\u043D|BND2$|MMK0K|NPR2\u0930\u0941|AWG2Afl.|SRD2$|PLN2z\u0142|AFN2\u060B|STN2Db|BOB2Bs.|RON2lei|"
		+ "LKR2\u0DBB\u0DD4.|ALL0Lek\u00EB|MKD2den|RSD2\u0434\u0438\u043D.|RSD0RSD|SYP2\u0720.\u0723.\u200F|LKR2Rs.|TJS2\u0441\u043C\u043D|THB2\u0E3F|TMT2m.|"
		+ "TRY2\u20BA|UZS2\u0441\u045E\u043C|UZS2so\u02BBm|VND2\u20AB|HKD2HK$|MOP2MOP|TWD2NT$";
	#end

	private static var __likely:Map<String, String>;
	private static var __names:Array<String>;

	/**
		The names of the locales there is data for.
	**/
	public static function getNames():Array<String>
	{
		return __getNames().copy();
	}

	private static function __getNames():Array<String>
	{
		if (__names == null)
		{
			__names = [];
			for (group in NAMES.split("|"))
			{
				var parts = group.split(" ");
				var language = parts.shift();
				for (part in parts)
				{
					var name = part == "." ? language : language + "-" + part;
					#if (js && html5)
					if (!isAvailable(name)) continue;
					#end
					__names.push(name);
				}
			}
		}
		return __names;
	}

	/**
		The place of a locale in the names, which is its place in the tables.
	**/
	public static function indexOf(name:String):Int
	{
		return __getNames().indexOf(name);
	}

	public static function isAvailable(name:String):Bool
	{
		#if (js && html5)
		try
		{
			return untyped Intl.NumberFormat(name).resolvedOptions().locale == name;
		}
		catch (e:Dynamic)
		{
			// a name that is no language tag
			return false;
		}
		#else
		return indexOf(name) >= 0;
		#end
	}

	/**
		The name of the user's own locale, or of the nearest one there is data
		for.
	**/
	public static function getDefaultName():String
	{
		#if (js && html5)
		return untyped Intl.NumberFormat().resolvedOptions().locale;
		#else
		var name:String = null;
		#if lime
		name = lime.system.Locale.currentLocale;
		#end
		if (name == null) name = Capabilities.language;
		if (name == null) return FALLBACK;
		var wanted = new LocaleName(name);
		var found = find(wanted);
		if (found == null) found = findElsewhere(wanted);
		return found == null ? FALLBACK : found;
		#end
	}

	/**
		Gives the name of the locale that a name stands for, or `null` if there
		is no data for it.
	**/
	public static function find(name:LocaleName):String
	{
		var language = name.language;
		var script = name.script != "" ? name.script : getLikelyScript(language, name.region);
		var region = name.region != "" ? name.region : getLikelyRegion(language, name.script);
		var candidates = [
			__join([language, name.script, name.region, name.variant]),
			__join([language, name.script, name.region]),
			__join([language, script, region])
		];
		if (getLikelyScript(language, region) == script) candidates.push(__join([language, region]));
		if (region == getLikelyRegion(language, script))
		{
			candidates.push(__join([language, script]));
			if (getLikelyScript(language) == script) candidates.push(language);
		}
		for (candidate in candidates)
		{
			if (isAvailable(candidate)) return candidate;
		}
		return null;
	}

	/**
		Gives the name of the locale that has the language of a name as it is
		written in another region, or `null` if there is no data for it.
	**/
	public static function findElsewhere(name:LocaleName):String
	{
		var script = name.script != "" ? name.script : getLikelyScript(name.language, name.region);
		var found = find(new LocaleName(__join([name.language, script])));
		// where Windows takes the first region, not the likely one
		if (found == "zh-TW") found = "zh-HK";
		if (found == null) return null;
		var ofRegion = new EReg("^" + found + "(-" + script + ")?-([A-Z]{2}|[0-9]{3})$", "");
		for (other in __getNames())
		{
			if (ofRegion.match(other)) return other;
		}
		return found;
	}

	/**
		The script a language is most likely written in, or an empty string for
		a language that is not known.
	**/
	public static function getLikelyScript(language:String, region:String = ""):String
	{
		return switch (language + "-" + region)
		{
			case "az-IR", "ha-SD", "pa-PK", "uz-AF": "Arab";
			case "ku-TR": "Latn";
			case "mn-CN": "Mong";
			case "zh-HK", "zh-MO", "zh-TW": "Hant";
			default: __getLikely(language).substr(0, 4);
		}
	}

	/**
		The region a language is most likely from, or an empty string for a
		language that is not known.
	**/
	public static function getLikelyRegion(language:String, script:String = ""):String
	{
		return switch (language + "-" + script)
		{
			case "az-Arab": "IR";
			case "ku-Latn": "TR";
			case "mn-Mong": "CN";
			case "pa-Arab": "PK";
			case "uz-Arab": "AF";
			case "zh-Hant": "TW";
			default: __getLikely(language).substr(4);
		}
	}

	private static function __getLikely(language:String):String
	{
		if (__likely == null)
		{
			__likely = new Map();
			var entry = ~/^([a-z]+)([A-Z]*)$/;
			for (group in LIKELY.split("|"))
			{
				var parts = group.split(" ");
				var script = parts.shift();
				for (part in parts)
				{
					if (entry.match(part)) __likely.set(entry.matched(1), script + entry.matched(2));
				}
			}
		}
		return __likely.exists(language) ? __likely.get(language) : "";
	}

	private static function __join(parts:Array<String>):String
	{
		return [for (part in parts) if (part != "") part].join("-");
	}

	/**
		How a locale writes numbers.
	**/
	public static function getNumberText(name:String):NumberText
	{
		var text = new NumberText();
		#if (js && html5)
		__readParts(text, untyped Intl.NumberFormat(name, {minimumFractionDigits: text.fractionalDigits}));
		#else
		var record = __getRecord(NUMBERS, name, 0, 1).split("_");
		__readRecord(text, record);
		text.setDigitsType(Std.parseInt(record[4]));
		text.setFractionalDigits(Std.parseInt(record[5]));
		#end
		return text;
	}

	/**
		How a locale writes amounts of money, in its region's own currency.
	**/
	public static function getCurrencyText(name:String):NumberText
	{
		var text = new NumberText();
		#if (js && html5)
		text.currencyISOCode = __getCurrency(new LocaleName(name));
		__readParts(text, untyped Intl.NumberFormat(name, {style: "currency", currency: text.currencyISOCode}));
		#else
		var record = __getRecord(CURRENCIES, name, 1, 1).split("_");
		__readRecord(text, record);
		text.positiveFormat = Std.parseInt(record[4]);
		text.setDigitsType(getNumberText(name).digitsType);
		var symbol = __getRecord(SYMBOLS, name, 2, 2);
		text.currencyISOCode = symbol.substr(0, 3);
		text.setFractionalDigits(Std.parseInt(symbol.charAt(3)));
		text.currencySymbol = symbol.substr(4);
		#end
		return text;
	}

	#if (js && html5)
	private static function __getCurrency(name:LocaleName):String
	{
		var region = name.region != "" ? name.region : getLikelyRegion(name.language, name.script);
		for (group in REGIONS.split("|"))
		{
			var parts = group.split(" ");
			if (parts.indexOf(region) > 0) return parts[0];
		}
		// what the locales without a country of their own have
		return "XDR";
	}

	/**
		Finds out how a browser's formatter writes from what it writes.
	**/
	private static function __readParts(text:NumberText, format:Dynamic):Void
	{
		text.setFractionalDigits(format.resolvedOptions().minimumFractionDigits);
		// the number of digits in each group, the last group first
		var groups:Array<Int> = [];
		var negative = "";
		// some languages group the digits only of numbers with five or more
		for (part in (format.formatToParts(-12345678.9) : Array<Dynamic>))
		{
			var value:String = part.value;
			switch ((part.type : String))
			{
				case "integer":
					var digits = CodePoints.split(value);
					if (groups.length == 0)
					{
						negative += "n";
						text.setDigitsType(digits[0] - 1);
					}
					groups.unshift(digits.length);
				case "group":
					text.setGroupingSeparator(value);
				case "decimal":
					text.setDecimalSeparator(value);
				case "minusSign":
					negative += "-";
				case "currency":
					negative += "$";
					text.currencySymbol = value;
				case "literal":
					negative += __readLiteral(value);
			}
		}
		if (groups.length < 2)
		{
			text.setGroupingPattern("*");
		}
		else
		{
			text.setGroupingPattern(groups[1] < groups[0] ? groups[0] + ";" + groups[1] + ";*" : groups[0] + ";*");
		}
		var positive = "";
		for (part in (format.formatToParts(1) : Array<Dynamic>))
		{
			switch ((part.type : String))
			{
				case "integer":
					positive += "n";
				case "currency":
					positive += "$";
				case "literal":
					positive += __readLiteral(part.value);
			}
		}
		text.setPatterns(negative, positive);
	}

	/**
		What a pattern has for the text between a number and a currency, which
		may be a space of any kind and marks for the direction of the text.
	**/
	private static function __readLiteral(value:String):String
	{
		return ~/[\s\u00A0\u202F]/.match(value) ? " " : ~/[()]/.match(value) ? value : "";
	}
	#else
	private static function __getRecord(table:String, name:String, place:Int, length:Int):String
	{
		var index = indexOf(name) * 4 + place;
		var record = 0;
		for (i in 0...length)
		{
			record = record * 64 + DATA_DIGITS.indexOf(DATA.charAt(index + i));
		}
		return table.split("|")[record];
	}

	private static function __readRecord(text:NumberText, record:Array<String>):Void
	{
		text.setDecimalSeparator(record[0]);
		text.setGroupingSeparator(record[1]);
		text.setGroupingPattern(record[2]);
		text.negativeFormat = Std.parseInt(record[3]);
	}
	#end
}
#end
