package openfl.data._internal;

#if (!flash && (!flash_doc_gen || air_doc_gen))

/**
	The first statement of a SQL text, cut into tokens: what kind it is, its
	parameters, and the parts that OpenFL has to rewrite because SQLite treats
	them in another way than AIR.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:noCompletion class SQLText
{
	private static inline var MAX_PARAMETER:Int = 999;

	/**
		The words that end the type of a column in a `CREATE TABLE` statement.
	**/
	private static var CONSTRAINTS:Array<String> = [
		"CONSTRAINT", "PRIMARY", "NOT", "NULL", "UNIQUE", "CHECK", "DEFAULT", "COLLATE", "REFERENCES", "GENERATED", "AS", "ON"
	];

	/**
		The words that begin a constraint of a whole table.
	**/
	private static var TABLE_CONSTRAINTS:Array<String> = ["CONSTRAINT", "PRIMARY", "UNIQUE", "CHECK", "FOREIGN"];

	/**
		The statements that AIR has methods for, and does not take as SQL.
	**/
	private static var REFUSED:Map<String, Array<Dynamic>> = [
		"PRAGMA" => ["PRAGMA is not allowed in SQL.", 2005],
		"VACUUM" => ["VACUUM is not allowed from SQL.", 2037],
		"ATTACH" => ["ATTACH is not allowed from SQL.", 2053],
		"DETACH" => ["ATTACH is not allowed from SQL.", 2053],
		"ANALYZE" => ["ANALYZE is not allowed in SQL.", 2051],
		"BEGIN" => ["BEGIN is not allowed in SQL.", 2083],
		"COMMIT" => ["COMMIT is not allowed in SQL.", 2084],
		"END" => ["COMMIT is not allowed in SQL.", 2084],
		"ROLLBACK" => ["ROLLBACK is not allowed in SQL.", 2085],
		"SAVEPOINT" => ["SAVEPOINT is not allowed in SQL.", 2506],
		"RELEASE" => ["RELEASE is not allowed in SQL.", 2507]
	];

	/**
		The tables of SQLite itself, which AIR hides.
	**/
	private static var HIDDEN_TABLES:Array<String> = [
		"sqlite_master", "sqlite_temp_master", "sqlite_schema", "sqlite_temp_schema", "sqlite_sequence", "sqlite_stat1"
	];

	/**
		What the statement does: its first word in upper case, or for a
		statement that begins with `WITH`, the word after the common tables.
	**/
	public var kind:String;

	/**
		The parameters in the order of their numbers: the name of each, or
		`null` for one without.
	**/
	public var parameters:Array<String>;

	public var tokens:Array<SQLToken>;

	private var __lastEnd:Int;
	private var __lastStart:Int;
	private var __source:String;

	/**
		The place of the first token that is not part of the common tables of
		a `WITH` clause.
	**/
	private var __start:Int;

	public function new(source:String)
	{
		__source = source;
		parameters = [];
		tokens = [];
		__start = 0;
		__scan();
		kind = __findKind();
	}

	/**
		Throws the error that AIR has for a statement that SQLite would take.
	**/
	public function check():Void
	{
		if (tokens.length == 0) throw SQLFailure.createPlain(3133);
		if (REFUSED.exists(kind))
		{
			var refusal = REFUSED[kind];
			throw SQLFailure.create(refusal[0], refusal[1]);
		}
		if (kind == "CREATE" && __is(1, "VIRTUAL"))
		{
			throw SQLFailure.create("CREATE VIRTUAL TABLE is not allowed in SQL.", 2038);
		}
		for (token in tokens)
		{
			if (token.type == SQLToken.WORD && token.text.charAt(0) == "$")
			{
				throw SQLFailure.create("no such column: '" + token.text + "'", 2036, [token.text]);
			}
			if ((token.type == SQLToken.WORD || token.type == SQLToken.QUOTED) && HIDDEN_TABLES.indexOf(token.getName().toLowerCase()) != -1)
			{
				throw SQLFailure.create("no such table: '" + token.getName() + "'", 2013, [token.getName()]);
			}
		}
	}

	/**
		The view that a `CREATE VIEW` makes, or `null` for any other statement.
	**/
	public function getView():SQLAssignments
	{
		var i = __is(1, "VIEW") ? 2 : 3;
		if (kind != "CREATE" || !__is(i - 1, "VIEW")) return null;
		var database = i == 2 ? "main" : "temp";
		if (__is(i, "IF")) i += 3;
		var result = __readTarget(i);
		if (result.database == null) result.database = database;
		return result;
	}

	/**
		The text of the statement, with some of its tokens replaced. `replace`
		is called with the place of a token, and returns `null` to leave it.
	**/
	public function render(replace:Int->String, from:Int = 0, to:Int = -1):String
	{
		if (to == -1) to = tokens.length;
		if (from >= to) return "";
		var buffer = new StringBuf();
		var position = tokens[from].start;
		for (i in from...to)
		{
			var token = tokens[i];
			buffer.add(__source.substring(position, token.start));
			var text = replace(i);
			buffer.add(text != null ? text : token.text);
			position = token.end;
		}
		return buffer.toString();
	}

	/**
		The text of the statement as it was given.
	**/
	public function getText():String
	{
		return __source.substring(tokens[0].start, tokens[tokens.length - 1].end);
	}

	/**
		What AIR names in the error for a statement that ends too soon: what
		comes last in it, even if that is a comment, spaces or the semicolon.
	**/
	public function getLastText():String
	{
		return __source.substring(__lastStart, __lastEnd);
	}

	/**
		Whether the statement reads or writes a table, and so locks the
		database when a transaction is open.
	**/
	public function usesTable():Bool
	{
		if (kind != "SELECT" && kind != "VALUES") return true;
		for (token in tokens)
		{
			if (token.word == "FROM") return true;
		}
		return false;
	}

	/**
		Whether the statement joins the rows of several `SELECT`s.
	**/
	public function isCompound():Bool
	{
		for (token in tokens)
		{
			if (token.depth == 0 && (token.word == "UNION" || token.word == "INTERSECT" || token.word == "EXCEPT")) return true;
		}
		return false;
	}

	/**
		Whether the columns have the types that the first `SELECT` gives them.
		AIR loses these when it has to put the rows of several `SELECT`s aside,
		to sort or to compare them.
	**/
	public function keepsTypes():Bool
	{
		if (!isCompound()) return true;
		for (i in 0...tokens.length)
		{
			if (tokens[i].depth != 0) continue;
			if (tokens[i].word == "INTERSECT" || tokens[i].word == "EXCEPT" || tokens[i].word == "ORDER") return false;
			if (tokens[i].word == "UNION" && !__is(i + 1, "ALL")) return false;
		}
		return true;
	}

	/**
		The table that a `DELETE` statement removes all the rows of, or `null`
		for another statement.
	**/
	public function getEmptiedTable():String
	{
		return kind == "DELETE" && __find("WHERE", 0) == -1 ? __readTarget(__start + 2).table : null;
	}

	/**
		The columns of a `CREATE TABLE` statement, or the one of an `ALTER
		TABLE ADD` statement, each as the place of its name, the first token of
		its type and the one after its type.
	**/
	public function getColumns():Array<SQLColumnText>
	{
		var columns:Array<SQLColumnText> = [];
		if (kind == "ALTER")
		{
			var i = __find("ADD", 0);
			if (i == -1) return columns;
			i++;
			if (__is(i, "COLUMN")) i++;
			columns.push(__readColumn(i, tokens.length));
			return columns;
		}
		// CREATE TABLE ... AS SELECT has no list of columns, and what a virtual
		// table has in its brackets is for its module alone
		if (kind != "CREATE" || !(__is(1, "TABLE") || __is(2, "TABLE") && !__is(1, "VIRTUAL")) || __find("SELECT", 0) != -1) return columns;

		var open = __find("(", 0);
		if (open == -1) return columns;
		for (part in __split(open + 1, __findClose(open)))
		{
			if (TABLE_CONSTRAINTS.indexOf(tokens[part.start].word) == -1) columns.push(__readColumn(part.start, part.end));
		}
		return columns;
	}

	/**
		The places where an `INSERT` or `UPDATE` statement gives a value to a
		column, or `null` if the statement gives none that way.
	**/
	public function getAssignments():SQLAssignments
	{
		return switch (kind)
		{
			case "INSERT", "REPLACE": __readInsert();
			case "UPDATE": __readUpdate();
			default: null;
		}
	}

	/**
		The casts, whose types SQLite does not all know.
	**/
	public function getCasts():Array<SQLCastText>
	{
		var casts:Array<SQLCastText> = [];
		for (i in 0...tokens.length)
		{
			if (tokens[i].word != "CAST" || !__is(i + 1, "(")) continue;
			var end = __findClose(i + 1);
			// The last AS is that of the cast, whatever its value has
			var valueEnd = -1;
			for (j in i + 2...end)
			{
				if (tokens[j].word == "AS") valueEnd = j;
			}
			// Without a type, it is SQLite that tells of the error
			if (valueEnd == -1 || valueEnd == end - 1) continue;
			casts.push({
				start: i,
				value: i + 2,
				valueEnd: valueEnd,
				end: end,
				type: __source.substring(tokens[valueEnd + 1].start, tokens[end - 1].end),
				isColumn: kind == "SELECT" && __isWholeColumn(i, end)
			});
		}
		return casts;
	}

	/**
		The columns of the statement's first `SELECT`, as they are written.
	**/
	public function getResultColumns():Array<SQLResultColumnText>
	{
		var start = __start + 1;
		if (__is(start, "DISTINCT") || __is(start, "ALL")) start++;
		var end = start;
		while (end < tokens.length && !(tokens[end].depth == 0 && __endsColumns(tokens[end].word)))
		{
			end++;
		}
		return [
			for (part in __split(start, end))
				{
					text: __source.substring(tokens[part.start].start, tokens[part.end - 1].end),
					hasAlias: __hasAlias(part.start, part.end),
					isAll: tokens[part.end - 1].text == "*"
				}
		];
	}

	/**
		The table whose index, primary key or unique columns are to have the
		column, or `null` if the statement makes none with it.
	**/
	public function getIndexedTable(column:String):String
	{
		if (kind != "CREATE") return null;
		if (__is(1, "INDEX") || __is(2, "INDEX")) return tokens[__find("ON", 0) + 1].getName();
		if (!(__is(1, "TABLE") || __is(2, "TABLE")) || __find("SELECT", 0) != -1) return null;
		var open = __find("(", 0);
		for (part in __split(open + 1, __findClose(open)))
		{
			var start = tokens[part.start].word == "CONSTRAINT" ? part.start + 2 : part.start;
			if (!__is(start, "PRIMARY") && !__is(start, "UNIQUE")) continue;
			for (i in start...part.end)
			{
				if (tokens[i].depth > tokens[start].depth && tokens[i].getName() == column) return tokens[open - 1].getName();
			}
		}
		return null;
	}

	/**
		The place of the `ORDER BY` or `LIMIT` that ends the statement, or the
		number of tokens.
	**/
	public function getOrderStart():Int
	{
		for (i in 0...tokens.length)
		{
			if (tokens[i].depth == 0 && (tokens[i].word == "LIMIT" || tokens[i].word == "ORDER")) return i;
		}
		return tokens.length;
	}

	private function __addParameter(token:SQLToken):Void
	{
		var name = token.text;
		if (name == "?")
		{
			token.parameter = parameters.length;
			parameters.push(null);
		}
		else if (name.charAt(0) == "?")
		{
			// one with many digits is no Int
			var number = Std.parseFloat(name.substr(1));
			if (number < 1 || number > MAX_PARAMETER)
			{
				throw SQLFailure.create("variable number must be between ?1 and ?" + MAX_PARAMETER, 2090, [Std.string(MAX_PARAMETER - 1)]);
			}
			token.parameter = Std.int(number) - 1;
			parameters[token.parameter] = name;
		}
		else
		{
			token.parameter = parameters.indexOf(name);
			if (token.parameter == -1)
			{
				token.parameter = parameters.length;
				parameters.push(name);
			}
		}
	}

	private function __endsColumns(word:String):Bool
	{
		return switch (word)
		{
			case "FROM", "WHERE", "GROUP", "HAVING", "ORDER", "LIMIT", "UNION", "INTERSECT", "EXCEPT": true;
			default: false;
		}
	}

	private function __find(word:String, from:Int):Int
	{
		for (i in from...tokens.length)
		{
			if (tokens[i].depth == 0 && tokens[i].word == word) return i;
		}
		return -1;
	}

	private function __findClose(open:Int):Int
	{
		for (i in open + 1...tokens.length)
		{
			if (tokens[i].depth == tokens[open].depth && tokens[i].text == ")") return i;
		}
		return -1;
	}

	private function __findKind():String
	{
		if (tokens.length == 0) return "";
		if (tokens[0].word != "WITH") return tokens[0].word;
		for (i in 0...tokens.length)
		{
			if (tokens[i].depth != 0) continue;
			switch (tokens[i].word)
			{
				case "SELECT", "INSERT", "UPDATE", "DELETE", "REPLACE", "VALUES":
					__start = i;
					return tokens[i].word;
				default:
			}
		}
		return "WITH";
	}

	private function __hasAlias(from:Int, to:Int):Bool
	{
		if (to - from < 2 || !tokens[to - 1].isName() || tokens[to - 1].word == "END") return false;
		// a name after AS, or after a value without one
		var before = tokens[to - 2];
		return before.text == ")" || before.type != SQLToken.SYMBOL && (before.type != SQLToken.WORD || !__isOperator(before.word));
	}

	private function __is(index:Int, word:String):Bool
	{
		return index < tokens.length && tokens[index].word == word;
	}

	private function __isOperator(word:String):Bool
	{
		return switch (word)
		{
			case "AND", "OR", "NOT", "IS", "IN", "LIKE", "GLOB", "MATCH", "REGEXP", "BETWEEN", "ESCAPE", "COLLATE", "ISNULL", "NOTNULL": true;
			default: false;
		}
	}

	private function __isWholeColumn(from:Int, to:Int):Bool
	{
		var before = tokens[from - 1];
		if (before.text != "," && before.word != "SELECT" && before.word != "DISTINCT" && before.word != "ALL") return false;
		var after = tokens[to + 1];
		if (after == null) return true;
		return after.text == "," || after.text == ")" || __endsColumns(after.word) || (after.isName() && !__isOperator(after.word));
	}

	private function __readColumn(from:Int, to:Int):SQLColumnText
	{
		var end = from + 1;
		while (end < to && !(tokens[end].type == SQLToken.WORD && CONSTRAINTS.indexOf(tokens[end].word) != -1))
		{
			end++;
		}
		var isAutoIncrement = false;
		var collation:String = null;
		for (i in end + 1...to)
		{
			if (tokens[i].word == "AUTOINCREMENT") isAutoIncrement = true;
			if (tokens[i - 1].word == "COLLATE") collation = tokens[i].getName();
		}
		var defaultValue:SQLSpan = null;
		for (i in end...to - 1)
		{
			if (tokens[i].word != "DEFAULT" || tokens[i].depth != tokens[from].depth) continue;
			var last = tokens[i + 1].text == "(" ? __findClose(i + 1) : tokens[i + 1].text == "-" || tokens[i + 1].text == "+" ? i + 2 : i + 1;
			defaultValue = {start: i + 1, end: last + 1};
			break;
		}
		var type = "";
		var typeToken = -1;
		var lengthToken = -1;
		var isTypeQuoted = end > from + 1 && tokens[from + 1].isQuoted();
		if (isTypeQuoted)
		{
			// SQLite reads no further than the closing quote
			type = tokens[from + 1].getName();
			typeToken = from + 1;
		}
		else if (end > from + 1)
		{
			type = __source.substring(tokens[from + 1].start, tokens[end - 1].end);
			typeToken = end - 1;
			if (tokens[typeToken].text == ")")
			{
				for (i in from + 2...typeToken)
				{
					if (tokens[i].text == "(") lengthToken = i;
				}
			}
		}
		return {
			name: tokens[from].getName(),
			type: type,
			typeToken: typeToken,
			lengthToken: lengthToken,
			isTypeQuoted: isTypeQuoted,
			isAutoIncrement: isAutoIncrement,
			collation: collation,
			defaultValue: defaultValue
		};
	}

	private function __readInsert():SQLAssignments
	{
		var result = __readTarget(__find("INTO", __start) + 1);
		if (result == null) return null;
		var i = result.next;
		if (__is(i, "("))
		{
			var close = __findClose(i);
			result.columns = [for (part in __split(i + 1, close)) tokens[part.start].getName()];
			i = close + 1;
		}
		result.next = i;
		if (__is(i, "SELECT") || __is(i, "WITH"))
		{
			result.isSelect = true;
			return result;
		}
		if (__is(i, "DEFAULT"))
		{
			result.columns = [];
			return result;
		}
		if (!__is(i, "VALUES")) return null;
		do
		{
			var close = __findClose(i + 1);
			result.rows.push(__split(i + 2, close));
			i = close + 1;
		}
		while (__is(i, ","));
		// what follows is not for this table: ON CONFLICT, RETURNING
		result.end = i;
		return result;
	}

	/**
		The table that a statement writes to, whose name is at `i`.
	**/
	private function __readTarget(i:Int):SQLAssignments
	{
		if (i >= tokens.length) return null;
		var database:String = null;
		var table = tokens[i].getName();
		i++;
		if (__is(i, "."))
		{
			if (i + 1 >= tokens.length) return null;
			database = table;
			table = tokens[i + 1].getName();
			i += 2;
		}
		return {
			database: database,
			table: table,
			columns: null,
			rows: [],
			isSelect: false,
			next: i,
			end: tokens.length
		};
	}

	private function __readUpdate():SQLAssignments
	{
		var i = __start + 1;
		if (__is(i, "OR")) i += 2;
		var result = __readTarget(i);
		var set = __find("SET", i);
		if (result == null) return null;
		var end = set + 1;
		while (end < tokens.length && !(tokens[end].depth == 0 && __endsColumns(tokens[end].word) || tokens[end].word == "RETURNING"))
		{
			end++;
		}
		result.columns = [];
		var row:Array<SQLSpan> = [];
		for (part in __split(set + 1, end))
		{
			if (!__is(part.start + 1, "=")) return null;
			result.columns.push(tokens[part.start].getName());
			row.push({start: part.start + 2, end: part.end});
		}
		if (row.length == 0) return null;
		result.rows.push(row);
		return result;
	}

	private function __scan():Void
	{
		var length = __source.length;
		var position = 0;
		var depth = 0;
		while (position < length)
		{
			var code = StringTools.fastCodeAt(__source, position);
			var next = StringTools.fastCodeAt(__source, position + 1);
			// AIR hands SQLite a string that ends with the first NUL
			if (code == 0) break;
			var end = position + 1;
			__lastStart = position;
			__lastEnd = end;
			if (code <= " ".code)
			{
				while (StringTools.isSpace(__source, end))
				{
					end++;
				}
				__lastEnd = position = end;
				continue;
			}
			if (code == "-".code && next == "-".code)
			{
				var line = __source.indexOf("\n", position);
				__lastEnd = position = line == -1 ? length : line;
				continue;
			}
			if (code == "/".code && next == "*".code)
			{
				var close = __source.indexOf("*/", position + 2);
				__lastEnd = position = close == -1 ? length : close + 2;
				continue;
			}

			var type = SQLToken.SYMBOL;
			if (code == "'".code || code == "\"".code || code == "`".code || code == "[".code)
			{
				type = code == "'".code ? SQLToken.STRING : SQLToken.QUOTED;
				end = __skipQuoted(position, code == "[".code ? "]".code : code, code != "[".code);
			}
			else if ((code == "x".code || code == "X".code) && next == "'".code)
			{
				type = SQLToken.BLOB;
				end = __skipQuoted(position + 1, next, false);
			}
			else if (code >= "0".code && code <= "9".code || code == ".".code && next >= "0".code && next <= "9".code)
			{
				type = SQLToken.NUMBER;
				end = __skipNumber(position);
			}
			else if (code == "?".code || code == ":".code || code == "@".code || code == "#".code)
			{
				type = SQLToken.PARAMETER;
				end = __skipName(end);
				if (end == position + 1 && code != "?".code)
				{
					throw SQLFailure.create("unrecognized token: '" + __source.charAt(position) + "'", 2209, [__source.charAt(position)]);
				}
			}
			else if (__isNameCode(code))
			{
				type = SQLToken.WORD;
				end = __skipName(end);
			}

			if (code == ";".code && depth == 0)
			{
				if (tokens.length == 0 || __endsStatement())
				{
					// an empty statement before the first one is not the first
					if (tokens.length > 0) break;
					position = end;
					continue;
				}
			}
			if (code == ")".code) depth--;
			var token = new SQLToken(type, __source.substring(position, end), position, end, depth);
			if (code == "(".code) depth++;
			if (type == SQLToken.PARAMETER) __addParameter(token);
			tokens.push(token);
			__lastEnd = position = end;
		}
	}

	/**
		Whether a semicolon after the tokens read so far ends the statement: in
		`CREATE TRIGGER`, only the one after `END` does.
	**/
	private function __endsStatement():Bool
	{
		if (!__is(0, "CREATE") || !(__is(1, "TRIGGER") || __is(2, "TRIGGER"))) return true;
		return __is(tokens.length - 1, "END");
	}

	private function __isNameCode(code:Int):Bool
	{
		return code >= "a".code && code <= "z".code || code >= "A".code && code <= "Z".code || code >= "0".code && code <= "9".code
			|| code == "_".code || code == "$".code || code > 127;
	}

	private function __skipName(position:Int):Int
	{
		while (__isNameCode(StringTools.fastCodeAt(__source, position)))
		{
			position++;
		}
		return position;
	}

	private function __skipNumber(position:Int):Int
	{
		position++;
		while (true)
		{
			var code = StringTools.fastCodeAt(__source, position);
			var isSign = code == "+".code || code == "-".code;
			// one after an E is that of the exponent
			if (isSign ? __source.charAt(position - 1).toUpperCase() != "E" : code != ".".code && !__isNameCode(code)) return position;
			position++;
		}
	}

	private function __skipQuoted(position:Int, quote:Int, doubled:Bool):Int
	{
		position++;
		while (position < __source.length)
		{
			if (StringTools.fastCodeAt(__source, position) == quote)
			{
				if (!doubled || StringTools.fastCodeAt(__source, position + 1) != quote) return position + 1;
				position++;
			}
			position++;
		}
		return position;
	}

	/**
		The parts between commas of the tokens from `from` to `to`.
	**/
	private function __split(from:Int, to:Int):Array<SQLSpan>
	{
		var parts:Array<SQLSpan> = [];
		if (from >= to) return parts;
		var depth = tokens[from].depth;
		var start = from;
		for (i in from...to)
		{
			if (tokens[i].depth == depth && tokens[i].text == ",")
			{
				parts.push({start: start, end: i});
				start = i + 1;
			}
		}
		parts.push({start: start, end: to});
		return parts;
	}
}

@:noCompletion typedef SQLSpan =
{
	var start:Int;
	var end:Int;
}

@:noCompletion typedef SQLAssignments =
{
	var database:String;
	var table:String;

	/**
		The columns that are given a value, or `null` for all.
	**/
	var columns:Array<String>;

	/**
		The value of each column, in each row of `VALUES`.
	**/
	var rows:Array<Array<SQLSpan>>;

	var isSelect:Bool;

	/**
		The place of `VALUES` or `SELECT`.
	**/
	var next:Int;

	/**
		The place after the values.
	**/
	var end:Int;
}

@:noCompletion typedef SQLCastText =
{
	var start:Int;
	var value:Int;
	var valueEnd:Int;
	var end:Int;
	var type:String;

	/**
		Whether the cast is all of a column of a `SELECT`.
	**/
	var isColumn:Bool;
}

@:noCompletion typedef SQLColumnText =
{
	var name:String;
	var type:String;

	/**
		The last token that the type is read from, or -1 without a type.
	**/
	var typeToken:Int;

	/**
		The bracket before the length that ends the type, as in `String(50)`,
		or -1 without one. SQLite takes nothing after the length.
	**/
	var lengthToken:Int;

	var isTypeQuoted:Bool;

	var isAutoIncrement:Bool;
	var collation:String;

	/**
		What the column holds in a row that is given no value for it, or `null`.
	**/
	var defaultValue:SQLSpan;
}

@:noCompletion typedef SQLResultColumnText =
{
	var text:String;
	var hasAlias:Bool;
	var isAll:Bool;
}
#end
