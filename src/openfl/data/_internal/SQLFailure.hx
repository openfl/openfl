package openfl.data._internal;

#if !flash
import openfl.errors.SQLError;

/**
	What went wrong in an operation, before it is known which: thrown inside
	the SQL classes, and turned into the SQLError object that AIR would give.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:noCompletion class SQLFailure
{
	private static var MESSAGES:Map<Int, String> = [
		3115 => "SQL Error.",
		3118 => "Operation aborted.",
		3119 => "Database file is currently locked.",
		3120 => "Table is locked.",
		3121 => "Out of memory.",
		3122 => "Attempt to write a readonly database.",
		3123 => "Database disk image is malformed.",
		3124 => "Insertion failed because database is full.",
		3125 => "Unable to open the database file.",
		3128 => "Disk I/O error occurred.",
		3130 => "Too much data for one row of a table.",
		3131 => "Abort due to constraint violation.",
		3132 => "Data type mismatch.",
		3133 => "An internal error occurred.",
		3134 => "Feature not supported on this operating system.",
		3137 => "An index specified for a parameter was out of range.",
		3138 => "File opened is not a database file.",
		3143 => "Unencrypted databases may not be reencrypted."
	];

	/**
		SQLite's messages, each with AIR's text for the same and the number that
		AIR gives it. A `$` and a digit in AIR's text stands for a part of the
		message, which is also one of the error's arguments; a `%` and a digit
		for one that is not.
	**/
	private static var DETAILS:Array<Array<Dynamic>> = [
		[~/^near "(.*)": syntax error$/, "near '$1': syntax error", 2003],
		[~/^RIGHT and FULL OUTER JOINs are not currently supported$/, null, 2008],
		[~/^a NATURAL join may not have an ON or USING clause$/, null, 2009],
		[~/^cannot have both ON and USING clauses in the same join$/, null, 2010],
		[
			~/^cannot join using column (.*) - column not present in both tables$/,
			"cannot join using column '$1' - column not present in both tables",
			2011
		],
		[
			~/^(?:only a single result allowed for a SELECT that is part of an expression|sub-select returns [0-9]+ columns - expected 1|row value misused)$/,
			"only a single result allowed for a SELECT that is part of an expression",
			2012
		],
		[~/^no such table: (.*)$/, "no such table: '$1'", 2013],
		[~/^no tables specified$/, null, 2014],
		[
			~/^([0-9]+[a-z]+) ORDER BY term out of range - should be between 1 and ([0-9]+)$/,
			"$1 ORDER BY term out of range - should be between 1 and $2",
			2016
		],
		[
			~/^ORDER BY clause should come after (.*) not before$/,
			"ORDER BY clause should come after '$1' not before",
			2020
		],
		[
			~/^LIMIT clause should come after (.*) not before$/,
			"LIMIT clause should come after '$1' not before",
			2021
		],
		[
			~/^SELECTs to the left and right of (.*) do not have the same number of result columns$/,
			"SELECTs to the left and right of '$1' do not have the same number of result columns",
			2022
		],
		[
			~/^(?:a GROUP BY clause is required before HAVING|HAVING clause on a non-aggregate query)$/,
			"a GROUP BY clause is required before HAVING",
			2023
		],
		[~/^aggregate functions are not allowed in the GROUP BY clause$/, null, 2024],
		[
			~/^DISTINCT aggregates must (?:have|take) exactly one argument$/,
			"DISTINCT aggregates must have exactly one argument",
			2025
		],
		[~/^trigger (.*) already exists$/, "trigger '$1' already exists", 2030],
		[~/^cannot create (BEFORE|AFTER) trigger on view: (.*)$/, "cannot create %1 trigger on view: '$2'", 2032],
		[
			~/^cannot create INSTEAD OF trigger on table: (.*)$/,
			"cannot create INSTEAD OF trigger on table: '$1'",
			2033
		],
		[~/^no such trigger: (.*)$/, "no such trigger: '$1'", 2034],
		[
			~/^no such column: "?([^"]*)"?(?: - should this be a string literal in single-quotes\?)?$/,
			"no such column: '$1'",
			2036
		],
		[~/^Cannot add a PRIMARY KEY column$/, null, 2046],
		[~/^Cannot add a UNIQUE column$/, null, 2047],
		[~/^Cannot add a NOT NULL column with default value NULL$/, null, 2048],
		[~/^Cannot add a column to a view$/, null, 2050],
		[~/^no such view: (.*)$/, "no such view: '$1'", 2058],
		[~/^temporary table name must be unqualified$/, null, 2060],
		[~/^(?:table|view) (.*) already exists$/, "table '$1' already exists", 2061],
		[
			~/^there is already another table or index with this name: (.*)$/,
			"table '$1' already exists",
			2061
		],
		[~/^there is already a table named (.*)$/, "table '$1' already exists", 2061],
		[~/^index (.*) already exists$/, "index '$1' already exists", 2062],
		[~/^there is already an index named (.*)$/, "index '$1' already exists", 2062],
		[~/^duplicate column name: (.*)$/, "column '$1' already exists", 2064],
		[~/^table "?([^"]*)"? has more than one primary key$/, "table '$1' has more than one primary key", 2065],
		[~/^AUTOINCREMENT is only allowed on an INTEGER PRIMARY KEY$/, null, 2066],
		[~/^no such collation sequence: (.*)$/, "no such collation sequence: '$1'", 2067],
		[~/^parameters are not allowed in views$/, null, 2068],
		[~/^use DROP VIEW to delete view (.*)$/, "use DROP VIEW to delete view '$1'", 2071],
		[~/^use DROP TABLE to delete table (.*)$/, "use DROP TABLE to delete table '$1'", 2072],
		[~/^views may not be indexed$/, null, 2077],
		[~/^no such index: (.*)$/, "no such index: '$1'", 2081],
		[~/^index associated with UNIQUE or PRIMARY KEY constraint cannot be dropped$/, null, 2082],
		[~/^unable to identify the object to be reindexed$/, null, 2087],
		[~/^cannot modify (.*) because it is a view$/, "cannot modify '$1' because it is a view", 2089],
		[~/^ambiguous column name: (.*)$/, "ambiguous column name: '$1'", 2093],
		[~/^no such function: (.*)$/, "no such function: '$1'", 2094],
		[
			~/^wrong number of arguments to function (.*)\(\)$/,
			"wrong number of arguments to function '$1'",
			2095
		],
		[~/^subqueries prohibited in CHECK constraints$/, null, 2096],
		[~/^RAISE\(\) may only be used within a trigger-program$/, null, 2099],
		[
			~/^table (.*) has ([0-9]+) columns but ([0-9]+) values were supplied$/,
			"table '$1' has $2 columns but $3 values were supplied",
			2100
		],
		[~/^([0-9]+) values for ([0-9]+) columns$/, "$1 values for $2 columns", 2100],
		[~/^too many attached databases - max ([0-9]+)$/, "too many attached databases - max $1", 2104],
		[~/^unable to open database: (.*)$/, "unable to open database: '$1'", 2201],
		[~/^cannot detach database (.*)$/, "cannot detach database: '$1'", 2203],
		[~/^unrecognized token: "(.*)"$/, "unrecognized token: '$1'", 2209],
		[~/^object name reserved for internal use: (.*)$/, "object name reserved for internal use: '$1'", 2402],
		[~/^view (.*) may not be altered$/, "view '$1' may not be altered", 2403],
		[
			~/^default value of column \[(.*)\] is not constant$/,
			"default value of column '$1' is not constant",
			2404
		],
		[~/^misuse of aggregate function (.*)\(\)$/, "misuse of aggregate function '$1'", 2406],
		[~/^misuse of aggregate: (.*)\(\)$/, "misuse of aggregate: '$1'", 2407],
		[~/^(?:no such|unknown) database:? (.*)$/, "no such database: '$1'", 2408],
		[~/^table (.*) has no column named (.*)$/, "table '$1' has no column named '$2'", 2409]
	];

	/**
		The messages that are about the whole operation, for which AIR has an
		error of its own. They are looked for anywhere in SQLite's text.
	**/
	private static var KINDS:Array<Array<Dynamic>> = [
		["readonly database", 3122],
		["database is locked", 3119],
		["Database is busy", 3119],
		["table is locked", 3120],
		["disk I/O error", 3128],
		["disk is full", 3124],
		["is malformed", 3123],
		["is not a database", 3138],
		["unable to open database file", 3125],
		["out of memory", 3121]
	];

	/**
		What a function says that fails as a statement runs. AIR gives an error
		without details for these.
	**/
	private static var RUNTIME:Array<String> = [
		"integer overflow",
		"ESCAPE expression must be a single character",
		"LIKE or GLOB pattern too complex",
		"string or blob too big",
		"SQL logic error",
		"unable to use function",
		"not authorized"
	];

	public var details(default, null):String;
	public var detailArguments(default, null):Array<String>;
	public var detailID(default, null):Int;
	public var errorID(default, null):Int;

	private function new(errorID:Int, details:String, detailID:Int, detailArguments:Array<String>)
	{
		this.errorID = errorID;
		this.details = details;
		this.detailID = detailID;
		this.detailArguments = detailArguments;
	}

	/**
		A failure with one of AIR's texts for the details.
	**/
	public static function create(details:String, detailID:Int, arguments_:Array<String> = null, errorID:Int = 3115):SQLFailure
	{
		return new SQLFailure(errorID, details, detailID, arguments_ == null ? [] : arguments_);
	}

	/**
		A failure that has no details.
	**/
	public static function createPlain(errorID:Int):SQLFailure
	{
		return new SQLFailure(errorID, "", -1, []);
	}

	/**
		The failure for a message of SQLite. `isRunning` says whether the
		statement had begun to run, and `errorID` is the number of the error for
		a message that is not about the whole operation.
	**/
	public static function fromMessage(message:String, isRunning:Bool = false, errorID:Int = 3115):SQLFailure
	{
		for (kind in KINDS)
		{
			if (message.indexOf(kind[0]) != -1) return createPlain(kind[1]);
		}
		for (detail in DETAILS)
		{
			var expression:EReg = detail[0];
			if (!expression.match(message)) continue;
			var text:String = detail[1] == null ? message : detail[1];
			var arguments_:Array<String> = [];
			var i = 1;
			while (text.indexOf("$" + i) != -1 || text.indexOf("%" + i) != -1)
			{
				var part = expression.matched(i);
				if (text.indexOf("$" + i) != -1) arguments_.push(part);
				text = StringTools.replace(StringTools.replace(text, "$" + i, part), "%" + i, part);
				i++;
			}
			// a name with its table or database is two arguments
			if ((detail[2] == 2013 || detail[2] == 2036) && arguments_[0].indexOf(".") != -1) arguments_ = arguments_[0].split(".");
			return new SQLFailure(errorID, text, detail[2], arguments_);
		}
		if (!isRunning) return new SQLFailure(errorID, message, -1, []);
		for (text in RUNTIME)
		{
			if (message.indexOf(text) != -1) return createPlain(3115);
		}
		// What is left is the text of a RAISE() in a trigger
		return new SQLFailure(3131, message, 2412, []);
	}

	public function toError(operation:String):SQLError
	{
		return new SQLError(operation, details, "Error #" + errorID + ": " + MESSAGES[errorID], errorID, detailID, detailArguments);
	}
}
#end
