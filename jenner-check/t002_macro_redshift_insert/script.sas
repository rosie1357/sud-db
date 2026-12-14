** Macro redshift_insert, copied directly from tool 1 code;

%macro redshift_insert(dsname);

	*get variable names and formats;
	proc contents data=&dsname. out=cnt (keep=name length type varnum formatd) noprint;
	run;

	*assign Redshift data type based on SAS format;
	data cnt (keep=name redshift_type varnum type);
		set cnt;
		if type=2 then redshift_type = cats('varchar(',length,')');
			else if type = 1 and formatd = 0 then redshift_type = 'bigint';
			else if type = 1 and formatd > 0 then redshift_type = 'float8';
	run;

	proc sql noprint;
		*get lists of variables and their types;
		select name, redshift_type, type
		into :varlist separated by ' ', :rtypelist separated by ' ', :typelist separated by ' '
		from cnt
		order by varnum;

		*get a count of variables;
		select count(*)
		into :varcount
		from cnt;
	quit;
	run;

	*create a dataset with the commands for inserting each row;
	data insertcmds (keep=insert);
		set &dsname end=eof;
		length insert $200.;
		insert = '(';
		*treat last variable differently, so only go through count - 1;
		%do j = 1 %to %eval(&varcount. - 1);
			*if numeric, the data can be uploaded without quotes;
			%if %scan(&typelist.,&j.) = 1 %then %do;
				insert = cats(insert,%scan(&varlist.,&j.),',');
			%end;		
			%else %do;
				insert = cats(insert,'''',%scan(&varlist.,&j.),''',');
			%end;
		%end;
		*this is for the last variable on the list;
		*if numeric, no quotes needed;
		%if %scan(&typelist.,&varcount.) = 1 %then %do;
			if not eof then insert = cats(insert,%scan(&varlist.,&varcount.),'),');
			else insert = cats(insert,%scan(&varlist.,&varcount.),');');
		%end;	
		%else %do;
			if not eof then insert = cats(insert,'''',%scan(&varlist.,&varcount.),'''),');
			else insert = cats(insert,'''',%scan(&varlist.,&varcount.),''');');
		%end;
	run;

	data createcmd;
		length create $200.;
		create = '';
		%do j = 1 %to %eval(&varcount. - 1);
			create = cats(create,"%scan(&varlist.,&j.) %scan(&rtypelist.,&j.,,s)",', ');
		%end;
		create = cats(create,"%scan(&varlist.,&varcount.) %scan(&rtypelist.,&varcount.,,s)");
	run;

	*build a text file of the needed SQL commands;
	filename inscmds "&indata./&dsname..txt";
	data _null_;
	set 
	    createcmd
		insertcmds end=eof;
	file inscmds;
	if _n_ = 1 then do;
		put 'execute(';
		put "create temp table &dsname. (";
		put create;
		put ');';
		put "insert into &dsname. values";
	end;
	else do;
	put insert;
	if eof then put ') by tmsis_passthrough;';
	end;
	run;

	 
	 proc datasets lib=work;
	 delete insertcmds createcmd cnt;
	 run;

%mend redshift_insert;

/* caller: a small state lookup, like the ones this macro uploads to Redshift */
%let indata=.;

data state_lookup;
	length submtg_state_cd $2 state $2;
	input submtg_state_cd $ state $ pop_rank;
	datalines;
01 AL 24
02 AK 48
04 AZ 14
06 CA 1
08 CO 21
;
run;

%redshift_insert(state_lookup);

data _null_;
	infile "&indata./state_lookup.txt";
	input;
	put _infile_;
run;
