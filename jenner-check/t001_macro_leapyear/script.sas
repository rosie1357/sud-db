** Macro to determine if year is leap year - must be divisible by 4 and NOT divisible by 100, unless also divisible by 400;

%macro leapyear;

	%if %sysfunc(mod(&year.,4)) = 0 and (%sysfunc(mod(&year.,100)) > 0 or %sysfunc(mod(&year.,400)) = 0)
	    %then %let leap=1;

	%else %let leap=0;

	%if &leap.=1 %then %let totdays=366;
	%else %let totdays=365;

%mend leapyear;

/* caller: exercise the macro on a few representative years */
%global leap totdays;
%macro try_years;
	%local y;
	%do y = 1900 %to 2000 %by 100;
		%let year=&y.;
		%leapyear;
		%put YEAR=&year. LEAP=&leap. TOTDAYS=&totdays.;
	%end;
	%do y = 2019 %to 2024;
		%let year=&y.;
		%leapyear;
		%put YEAR=&year. LEAP=&leap. TOTDAYS=&totdays.;
	%end;
%mend try_years;
%try_years;
