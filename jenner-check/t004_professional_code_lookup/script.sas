/* Mock of the worksheet that PROC IMPORT reads (GETNAMES=NO gives character columns A-D) */
data PROF_RAW;
	length A B C D $60;
	infile datalines dsd truncover;
	input A $ B $ C $ D $;
	datalines;
HCPCS codes,H0001*,Alcohol assessment,1 Dx required
CPT codes,99408,SBIRT 15-30 min,2 Dx or procedure
ICD-10 diagnosis,F10.20,Alcohol dependence,1 Dx required
ICD-9 diagnosis,303.90,Alcohol dependence,3 Other
CPT codes,99213,Office visit,Place of service 57 or 58
HCPCS codes,G0396,,1 Dx required
;
run;

DATA CODES_PROF;
LENGTH CODE_SOURCE  $10 CODE $15;
SET PROF_RAW;

	IF INDEX(UPCASE(D), "PLACE OF SERVICE") > 0 THEN RULE = 4;
	ELSE IF SUBSTR(D,1,1) = '1' THEN RULE = 1;
	ELSE IF SUBSTR(D,1,1) = '2' THEN RULE = 2;
	ELSE RULE = 3;

	IF UPCASE(SCAN(A, 1, " ")) IN ("HCPCS", "CPT") THEN CODE_SOURCE = "CPT";
	ELSE IF UPCASE(SCAN(A, 1, " ")) IN ("ICD-10","ICD-9") THEN CODE_SOURCE = "ICD";

	CODE = COMPRESS(B,"*");

	USE_DX = 1;

	CATEGORY = "PROF";

	IF NOT MISSING(C) THEN OUTPUT;
RUN;

title2 "QC creation of prof codes";

proc freq data=CODES_PROF;
	tables a * code_source * category d * rule / list missing;
run;

data CODES_PROF;
	set CODES_PROF;
	keep CODE_SOURCE CODE USE_DX RULE CATEGORY;
run;
