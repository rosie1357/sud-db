/* Mock of the worksheet that PROC IMPORT reads (GETNAMES=NO gives character columns A-E) */
data FAC_RAW;
	length A B C D E $60;
	infile datalines dsd truncover;
	input A $ B $ C $ D $ E $;
	datalines;
Overnight facility claims,Type of bill codes,0111,Inpatient hospital,1 Dx required
Overnight facility claims,Revenue codes,0116*,Room and board,2 Dx or procedure
Facility claims,HCPCS codes,H0010,Detox,1 Dx required
Facility claims,CPT codes,99213,Office visit,3 Procedure only
Facility claims,ICD-10 procedure codes,HZ2ZZZZ,Detox services,2 Dx or procedure
,,,,
;
run;

DATA FAC_ALL CODES_FAC (keep=CODE_SOURCE CODE USE_DX RULE CATEGORY) CODES_OFAC (keep=CODE_SOURCE CODE USE_DX RULE CATEGORY);
LENGTH CODE_SOURCE $10 CODE $15;
SET FAC_RAW;
if missing(A) then delete;

	IF SUBSTR(E,1,1) = '1' THEN RULE = 1;
	ELSE IF SUBSTR(E,1,1) = '2' THEN RULE = 2;
	ELSE RULE = 3;

	IF B = 'Type of bill codes' THEN CODE_SOURCE = "TOB";
	ELSE IF UPCASE(SCAN(B, 1, " ")) IN ("HCPCS", "CPT") THEN CODE_SOURCE = "CPT";
	ELSE IF UPCASE(SCAN(B, 1, " ")) IN ("ICD-10","ICD-9") THEN CODE_SOURCE = "ICD";
	ELSE IF UPCASE(SCAN(B, 1, " ")) = "REVENUE" THEN CODE_SOURCE = "REV";

	CODE = COMPRESS(C,"*");

	USE_DX = 1;

	IF A = 'Overnight facility claims' THEN CATEGORY = "OFAC";
	ELSE IF UPCASE(SCAN(A, 1, " ")) = "FACILITY" THEN CATEGORY = "FAC";

	OUTPUT FAC_ALL;

	IF CATEGORY = "OFAC" THEN OUTPUT CODES_OFAC;
	ELSE IF CATEGORY = "FAC" THEN OUTPUT CODES_FAC;
RUN;

title2 "QC creation of facility lists - full file";

proc freq data=FAC_ALL;
	tables a * b * code_source * category e * rule / list missing;
run;

title2 "QC creation of facility lists - OFAC only";

proc freq data=CODES_OFAC;
	tables category * code_source / list missing;;
run;

title2 "QC creation of facility lists - FAC only";

proc freq data=CODES_FAC;
	tables category * code_source / list missing;;
run;

