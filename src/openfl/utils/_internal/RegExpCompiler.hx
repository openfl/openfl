package openfl.utils._internal;

/**
	Compiles the source of a regular expression into a RegExpProgram, with
	the syntax and rules of Flash Player's engine: PCRE2 10.22 in UTF mode
	with Unicode properties (UCP), and with the options avmplus sets,
	PCRE2_ALT_BSUX (`\uhhhh` and `\xhh` only, `\U` a letter),
	PCRE2_ALLOW_EMPTY_CLASS (`[]` matches nothing, `[^]` anything) and
	PCRE2_MATCH_UNSET_BACKREF (a back-reference to an unset group matches an
	empty string). A pattern PCRE2 would refuse gives null.
**/
@:noCompletion class RegExpCompiler
{
	public static inline var CASELESS:Int = 1;
	public static inline var MULTILINE:Int = 2;
	public static inline var DOTALL:Int = 4;
	public static inline var EXTENDED:Int = 8;
	public static inline var UNGREEDY:Int = 16;
	public static inline var DUPNAMES:Int = 32;

	// The most a program may hold, as PCRE2 refuses a pattern that compiles too large
	@:noCompletion private static inline var MAX_CODE:Int = 1048576;
	@:noCompletion private static inline var MAX_GROUPS:Int = 65535;
	@:noCompletion private static inline var MAX_REPEAT:Int = 65535;
	@:noCompletion private static inline var MAX_NAME:Int = 32;
	@:noCompletion private static inline var MAX_MARK:Int = 255;

	// What __firstUnit() gives for a node that says nothing about how a match starts, and for one with no single start
	@:noCompletion private static inline var FIRST_OPEN:Int = -2;
	@:noCompletion private static inline var FIRST_NONE:Int = -1;

	@:noCompletion private var __source:Array<Int>;
	@:noCompletion private var __pos:Int;
	@:noCompletion private var __end:Int;
	@:noCompletion private var __options:Int;
	@:noCompletion private var __inQuote:Bool;
	@:noCompletion private var __groupCount:Int;
	@:noCompletion private var __names:Array<String>;
	@:noCompletion private var __nameGroups:Array<Int>;
	@:noCompletion private var __refs:Array<RegExpReference>;
	@:noCompletion private var __openGroups:Array<Int>;
	@:noCompletion private var __groupNodes:Array<RegExpNode>;
	@:noCompletion private var __emitting:Array<Int>;
	@:noCompletion private var __program:RegExpProgram;
	@:noCompletion private var __atomicGroups:Map<Int, Bool>;
	@:noCompletion private var __alternationParents:Array<Int>;
	@:noCompletion private var __alternationMulti:Array<Bool>;
	@:noCompletion private var __alternationStack:Array<Int>;
	@:noCompletion private var __thens:Array<Int>;
	@:noCompletion private var __thenTargets:Array<Int>;
	@:noCompletion private var __inAtomic:Bool;
	@:noCompletion private var __assertDepth:Int;

	@:noCompletion private function new(source:String, options:Int)
	{
		__source = new RegExpSubject(source).chars;
		__pos = 0;
		__end = __source.length;
		__options = options;
		__inQuote = false;
		__groupCount = 0;
		__names = [];
		__nameGroups = [];
		__refs = [];
		__openGroups = [];
		__groupNodes = [];
		__emitting = [0];
		__atomicGroups = new Map();
		__alternationParents = [];
		__alternationMulti = [];
		__alternationStack = [];
		__thens = [];
		__thenTargets = [];
		__inAtomic = false;
		__assertDepth = 0;
		__program = new RegExpProgram();
	}

	/**
		Compiles `source` with the options (CASELESS, MULTILINE, DOTALL,
		EXTENDED), or gives null when PCRE2 would refuse the pattern.
	**/
	public static function compile(source:String, options:Int):RegExpProgram
	{
		var compiler = new RegExpCompiler(source, options);
		try
		{
			return compiler.__compile();
		}
		catch (e:RegExpCompileError)
		{
			return null;
		}
	}

	@:noCompletion private static function __error():Dynamic
	{
		throw new RegExpCompileError();
	}

	@:noCompletion private function __compile():RegExpProgram
	{
		var program = __program;
		__startOptions();
		var node = __parseAlternation(false);
		if (__pos < __end) __error();
		__resolve();
		for (then in __thens)
		{
			var target = __thenTarget(then);
			if (target >= 0) __thenTargets.push(target);
		}
		program.anchored = __isAnchored(node);
		var first = __firstUnit(node);
		if (first >= 0)
		{
			program.firstUnit = first & 0xFF;
			program.firstCaseless = first > 0xFF;
		}
		program.groupCount = __groupCount;
		for (i in 0...__groupCount + 1)
		{
			program.groupStarts.push(i == 0 ? 0 : -1);
			program.groupAlternations.push(i == 0 ? __alternationOf(node) : -1);
		}
		__emit(node);
		program.code.push(RegExpProgram.OP_MATCH);
		// The name table is in name order, and in group order for one name, as PCRE2's
		var order = [for (i in 0...__names.length) i];
		var names = __names;
		var groups = __nameGroups;
		order.sort(function(a, b)
		{
			if (names[a] < names[b]) return -1;
			if (names[a] > names[b]) return 1;
			return a - b;
		});
		for (i in order)
		{
			program.names.push(names[i]);
			program.nameGroups.push(groups[i]);
		}
		return program;
	}

	// Parsing

	@:noCompletion private inline function __peek(offset:Int = 0):Int
	{
		var at = __pos + offset;
		return at < __end ? __source[at] : -1;
	}

	@:noCompletion private function __startsWith(text:String):Bool
	{
		for (i in 0...text.length)
		{
			if (__peek(i) != StringTools.fastCodeAt(text, i)) return false;
		}
		return true;
	}

	/**
		Reads the items PCRE2 takes only at the very start of a pattern, such
		as `(*CR)` or `(*NOTEMPTY)`.
	**/
	@:noCompletion private function __startOptions():Void
	{
		var program = __program;
		while (__startsWith("(*"))
		{
			var items = [
				"UTF8)", "UTF)", "UCP)", "NO_AUTO_POSSESS)", "NO_DOTSTAR_ANCHOR)", "NO_JIT)", "NO_START_OPT)", "NOTEMPTY)", "NOTEMPTY_ATSTART)",
				"CR)", "LF)", "CRLF)", "ANYCRLF)", "ANY)", "BSR_ANYCRLF)", "BSR_UNICODE)"
			];
			var found = false;
			__pos += 2;
			for (item in items)
			{
				if (__startsWith(item))
				{
					__pos += item.length;
					found = true;
					switch (item)
					{
						case "NOTEMPTY)": program.notEmpty = true;
						case "NO_START_OPT)": program.noStartOptimize = true;
						case "NOTEMPTY_ATSTART)": program.notEmptyAtStart = true;
						case "CR)": program.newline = RegExpProgram.NEWLINE_CR;
						case "LF)": program.newline = RegExpProgram.NEWLINE_LF;
						case "CRLF)": program.newline = RegExpProgram.NEWLINE_CRLF;
						case "ANYCRLF)": program.newline = RegExpProgram.NEWLINE_ANYCRLF;
						case "ANY)": program.newline = RegExpProgram.NEWLINE_ANY;
						case "BSR_ANYCRLF)": program.bsrUnicode = false;
						case "BSR_UNICODE)": program.bsrUnicode = true;
						default:
					}
					break;
				}
			}
			if (!found)
			{
				for (item in ["LIMIT_MATCH=", "LIMIT_RECURSION="])
				{
					if (__startsWith(item))
					{
						__pos += item.length;
						var value = __readLimit();
						// The last limit of a pattern counts, and it can only lower the default one
						if (item == "LIMIT_MATCH=") program.matchLimit = value < RegExpProgram.MATCH_LIMIT ? Std.int(value) : RegExpProgram.MATCH_LIMIT;
						found = true;
						break;
					}
				}
			}
			if (!found)
			{
				__pos -= 2;
				break;
			}
		}
	}

	/**
		Reads the number of `(*LIMIT_MATCH=n)` and its closing parenthesis:
		32 bits without a sign, as PCRE2 checks them before each digit.
	**/
	@:noCompletion private function __readLimit():Float
	{
		var value:Float = 0;
		if (!__isDigit(__peek())) __error();
		while (__isDigit(__peek()))
		{
			if (value > 429496728) __error();
			value = value * 10 + __peek() - "0".code;
			__pos++;
		}
		__close();
		return value;
	}

	@:noCompletion private static function __isDigit(c:Int):Bool
	{
		return c >= "0".code && c <= "9".code;
	}

	/**
		Reads a decimal number, or gives -1 when there is none. One that
		PCRE2's check for 32 bits refuses is an error.
	**/
	@:noCompletion private function __readNumber():Int
	{
		var value = -1;
		while (__isDigit(__peek()))
		{
			if (value > 214748363) __error();
			value = (value < 0 ? 0 : value) * 10 + __peek() - "0".code;
			__pos++;
		}
		return value;
	}

	/**
		Skips what is not an item: white space and `#` comments with the x
		flag, `(?#...)` comments, and `\E` or an empty `\Q\E`.
	**/
	@:noCompletion private function __skipNoise():Void
	{
		while (__pos < __end)
		{
			var c = __source[__pos];
			if (__inQuote)
			{
				if (c == "\\".code && __peek(1) == "E".code)
				{
					__inQuote = false;
					__pos += 2;
					continue;
				}
				return;
			}
			if (__options & EXTENDED != 0)
			{
				var start = __pos;
				__skipSpace();
				if (__pos > start) continue;
			}
			if (c == "(".code && __peek(1) == "?".code && __peek(2) == "#".code)
			{
				__pos += 3;
				while (__pos < __end && __source[__pos] != ")".code)
				{
					__pos++;
				}
				if (__pos >= __end) __error();
				__pos++;
				continue;
			}
			if (c == "\\".code && __peek(1) == "E".code)
			{
				__pos += 2;
				continue;
			}
			if (c == "\\".code && __peek(1) == "Q".code)
			{
				__pos += 2;
				__inQuote = true;
				continue;
			}
			return;
		}
	}

	/**
		Skips the white space and the `#` comments of the x flag.
	**/
	@:noCompletion private function __skipSpace():Void
	{
		while (__pos < __end)
		{
			var c = __source[__pos];
			if (c == 0x20 || (c >= 0x09 && c <= 0x0D))
			{
				__pos++;
			}
			else if (c == "#".code)
			{
				// A comment runs to a newline, which goes with it
				var newline = 0;
				while (__pos < __end && newline == 0)
				{
					newline = RegExpProgram.newlineLength(__program.newline, __source, __pos, __end);
					__pos += newline == 0 ? 1 : newline;
				}
			}
			else
			{
				break;
			}
		}
	}

	@:noCompletion private function __parseAlternation(branchReset:Bool, conditional:Bool = false):RegExpNode
	{
		// Each alternation has an id, for (*THEN), which goes to the next alternative of the innermost one
		var id = __alternationParents.length;
		var stack = __alternationStack;
		__alternationParents.push(stack.length > 0 ? stack[stack.length - 1] : -1);
		__alternationMulti.push(false);
		stack.push(id);
		var alternatives = [];
		var groupBase = __groupCount;
		var groupMax = __groupCount;
		while (true)
		{
			alternatives.push(__parseSequence());
			if (__groupCount > groupMax) groupMax = __groupCount;
			if (__pos < __end && __source[__pos] == "|".code)
			{
				__pos++;
				if (branchReset) __groupCount = groupBase;
				continue;
			}
			break;
		}
		__groupCount = groupMax;
		stack.pop();
		// A conditional group's two branches are not alternatives to (*THEN)
		__alternationMulti[id] = alternatives.length > 1 && !conditional;
		return alternatives.length == 1 ? alternatives[0] : Alt(alternatives, id);
	}

	@:noCompletion private function __parseSequence():RegExpNode
	{
		var items = [];
		while (true)
		{
			__skipNoise();
			if (__pos >= __end) break;
			var c = __source[__pos];
			if (!__inQuote && (c == "|".code || c == ")".code)) break;
			var atom = __parseAtom();
			if (atom == null)
			{
				// An option setting or a callout: nothing for a quantifier to repeat
				__skipNoise();
				if (__quantifierAhead()) __error();
				continue;
			}
			items.push(__parseQuantifier(atom));
		}
		return items.length == 1 ? items[0] : Seq(items);
	}

	@:noCompletion private function __quantifierAhead():Bool
	{
		if (__inQuote) return false;
		var c = __peek();
		return c == "*".code || c == "+".code || c == "?".code || __bracesAhead();
	}

	/**
		Whether `{n}`, `{n,}` or `{n,m}` is at the position. Any other brace
		is a literal.
	**/
	@:noCompletion private function __bracesAhead():Bool
	{
		if (__peek() != "{".code || !__isDigit(__peek(1))) return false;
		var i = 1;
		while (__isDigit(__peek(i)))
		{
			i++;
		}
		if (__peek(i) == ",".code)
		{
			i++;
			while (__isDigit(__peek(i)))
			{
				i++;
			}
		}
		return __peek(i) == "}".code;
	}

	@:noCompletion private function __parseQuantifier(atom:RegExpNode):RegExpNode
	{
		__skipNoise();
		if (!__quantifierAhead()) return atom;
		var c = __source[__pos];
		__pos++;
		var min = 0;
		var max = -1;
		if (c == "{".code)
		{
			min = __readNumber();
			max = min;
			if (__peek() == ",".code)
			{
				__pos++;
				max = __readNumber();
			}
			__pos++;
			// Flash Player refuses 65535 copies too, though not {0,65535}
			if (min >= MAX_REPEAT || max > MAX_REPEAT) __error();
			if (max >= 0 && max < min) __error();
		}
		else
		{
			if (c == "+".code) min = 1;
			if (c == "?".code) max = 1;
		}
		// Only white space and comments of the x flag may come before the ? or + of the quantifier
		if (__options & EXTENDED != 0) __skipSpace();
		var kind = RegExpProgram.REPEAT_GREEDY;
		if (__peek() == "?".code)
		{
			__pos++;
			kind = RegExpProgram.REPEAT_LAZY;
		}
		else if (__peek() == "+".code)
		{
			__pos++;
			kind = RegExpProgram.REPEAT_POSSESSIVE;
		}
		if (__options & UNGREEDY != 0 && kind != RegExpProgram.REPEAT_POSSESSIVE)
		{
			kind = kind == RegExpProgram.REPEAT_LAZY ? RegExpProgram.REPEAT_GREEDY : RegExpProgram.REPEAT_LAZY;
		}
		__skipNoise();
		if (__quantifierAhead()) __error();
		return switch (atom)
		{
			case Assert(RegExpProgram.ASSERT_WORD_START), Assert(RegExpProgram.ASSERT_WORD_END):
				// PCRE2 reads [[:<:]] as \b(?=\w) and [[:>:]] as \b(?<=\w), and the quantifier takes the lookaround
				min == 0 ? Assert(RegExpProgram.ASSERT_WORD_BOUNDARY) : atom;
			case Assert(_), Keep, Verb(_, _), Accept(_, _), Fail:
				__error();
			case Look(RegExpProgram.LOOK_AHEAD, _), Look(RegExpProgram.LOOK_NOT_AHEAD, _), Behind(_, _, _):
				// PCRE2 repeats an assertion at most once
				min > 0 ? atom : Repeat(atom, 0, max == 0 ? 0 : 1, kind);
			case Never:
				// PCRE2 leaves [] as it is whatever the quantifier, {0} included
				atom;
			default:
				Repeat(atom, min, max, kind);
		}
	}

	@:noCompletion private function __literal(c:Int):RegExpNode
	{
		if (c == 0x0D || c == 0x0A) __program.hasCROrLF = true;
		return Char(c, __options & CASELESS != 0);
	}

	@:noCompletion private function __parseAtom():RegExpNode
	{
		var c = __source[__pos];
		if (__inQuote)
		{
			__pos++;
			return __literal(c);
		}
		switch (c)
		{
			case "(".code:
				return __parseGroup();
			case "[".code:
				return __parseClass();
			case ".".code:
				__pos++;
				return Any(__options & DOTALL != 0);
			case "^".code:
				__pos++;
				return Assert(__options & MULTILINE != 0 ? RegExpProgram.ASSERT_LINE_START : RegExpProgram.ASSERT_SUBJECT_START);
			case "$".code:
				__pos++;
				return Assert(__options & MULTILINE != 0 ? RegExpProgram.ASSERT_LINE_END : RegExpProgram.ASSERT_END_OR_FINAL_NEWLINE);
			case "\\".code:
				return __parseEscape();
			default:
				if (__quantifierAhead()) __error();
				__pos++;
				return __literal(c);
		}
	}

	@:noCompletion private static function __hexValue(c:Int):Int
	{
		if (c >= "0".code && c <= "9".code) return c - "0".code;
		if (c >= "a".code && c <= "f".code) return c - "a".code + 10;
		if (c >= "A".code && c <= "F".code) return c - "A".code + 10;
		return -1;
	}

	/**
		Reads exactly `count` hex digits, or gives -1 and moves nowhere.
	**/
	@:noCompletion private function __hexDigits(count:Int):Int
	{
		var value = 0;
		for (i in 0...count)
		{
			var digit = __hexValue(__peek(i));
			if (digit < 0) return -1;
			value = value * 16 + digit;
		}
		__pos += count;
		return value;
	}

	/**
		Reads the escapes that stand for one character, after the backslash
		and its letter. Gives -1 for a letter that is not one of them.
	**/
	@:noCompletion private function __escapeChar(c:Int, inClass:Bool):Int
	{
		switch (c)
		{
			case "a".code:
				return 0x07;
			case "e".code:
				return 0x1B;
			case "f".code:
				return 0x0C;
			case "n".code:
				return 0x0A;
			case "r".code:
				return 0x0D;
			case "t".code:
				return 0x09;
			case "b".code if (inClass):
				return 0x08;
			case "0".code:
				var value = 0;
				var i = 0;
				while (i < 2 && __peek() >= "0".code && __peek() <= "7".code)
				{
					value = value * 8 + __peek() - "0".code;
					__pos++;
					i++;
				}
				return value;
			case "o".code:
				if (__peek() != "{".code) __error();
				__pos++;
				var value = -1;
				while (__peek() >= "0".code && __peek() <= "7".code)
				{
					value = (value < 0 ? 0 : value) * 8 + __peek() - "0".code;
					if (value > 0x10FFFF) __error();
					__pos++;
				}
				if (value < 0 || __peek() != "}".code) __error();
				__pos++;
				return __checkCodePoint(value);
			case "x".code:
				// PCRE2_ALT_BSUX: \x takes exactly two hex digits, otherwise it is the letter x
				var value = __hexDigits(2);
				return value < 0 ? "x".code : value;
			case "u".code:
				// PCRE2_ALT_BSUX: \u takes exactly four hex digits, otherwise it is the letter u
				var value = __hexDigits(4);
				return value < 0 ? "u".code : __checkCodePoint(value);
			case "U".code:
				return "U".code;
			case "c".code:
				var next = __peek();
				if (next < 0x20 || next > 0x7E) __error();
				__pos++;
				if (next >= "a".code && next <= "z".code) next -= 32;
				return next ^ 0x40;
			default:
				if (c >= "1".code && c <= "7".code)
				{
					// An octal number of up to three digits
					var value = c - "0".code;
					var i = 0;
					while (i < 2 && __peek() >= "0".code && __peek() <= "7".code)
					{
						value = value * 8 + __peek() - "0".code;
						__pos++;
						i++;
					}
					return value;
				}
				// Perl's case escapes are errors; any other letter PCRE2 10.22 does not know is itself
				if (c == "l".code || c == "L".code) return -1;
				return c;
		}
	}

	@:noCompletion private static function __checkCodePoint(value:Int):Int
	{
		if (value > 0x10FFFF || (value >= 0xD800 && value <= 0xDFFF)) __error();
		return value;
	}

	@:noCompletion private function __setNode(set:RegExpCharSet):RegExpNode
	{
		set.finish();
		__program.sets.push(set);
		return Set(__program.sets.length - 1);
	}

	/**
		Adds the escapes that stand for a set (`\d`, `\p{L}` and the like) to
		`set`. False when `c` is not one of them.
	**/
	@:noCompletion private function __escapeSet(c:Int, set:RegExpCharSet):Bool
	{
		switch (c)
		{
			case "d".code, "D".code:
				set.addProperty(RegExpCharSet.PROPERTY_DIGIT, 0, c == "D".code);
			case "w".code, "W".code:
				set.addProperty(RegExpCharSet.PROPERTY_WORD, 0, c == "W".code);
			case "s".code, "S".code:
				set.addProperty(RegExpCharSet.PROPERTY_SPACE, 0, c == "S".code);
			case "h".code, "H".code:
				set.addProperty(RegExpCharSet.PROPERTY_HSPACE, 0, c == "H".code);
			case "v".code, "V".code:
				set.addProperty(RegExpCharSet.PROPERTY_VSPACE, 0, c == "V".code);
			case "p".code, "P".code:
				__parseProperty(set, c == "P".code);
			default:
				return false;
		}
		return true;
	}

	@:noCompletion private function __parseProperty(set:RegExpCharSet, negate:Bool):Void
	{
		var name = "";
		if (__peek() == "{".code)
		{
			__pos++;
			if (__peek() == "^".code)
			{
				negate = !negate;
				__pos++;
			}
			var buffer = new StringBuf();
			while (__pos < __end && __source[__pos] != "}".code)
			{
				buffer.addChar(__source[__pos]);
				__pos++;
			}
			if (__pos >= __end) __error();
			__pos++;
			name = buffer.toString();
		}
		else
		{
			if (__pos >= __end) __error();
			name = String.fromCharCode(__source[__pos]);
			__pos++;
		}
		var general = ["C", "L", "M", "N", "P", "S", "Z"].indexOf(name);
		var category = RegExpUnicode.categoryNames.indexOf(name);
		var script = RegExpUnicode.scriptNames.indexOf(name);
		if (general >= 0)
		{
			set.addProperty(RegExpCharSet.PROPERTY_GENERAL, general, negate);
		}
		else if (category >= 0)
		{
			set.addProperty(RegExpCharSet.PROPERTY_CATEGORY, category, negate);
		}
		else if (script >= 0)
		{
			set.addProperty(RegExpCharSet.PROPERTY_SCRIPT, script, negate);
		}
		else
		{
			var kind = switch (name)
			{
				case "Any": RegExpCharSet.PROPERTY_ANY;
				case "L&": RegExpCharSet.PROPERTY_CASED_LETTER;
				case "Xan": RegExpCharSet.PROPERTY_ALNUM;
				case "Xps", "Xsp": RegExpCharSet.PROPERTY_SPACE;
				case "Xwd": RegExpCharSet.PROPERTY_WORD;
				case "Xuc": RegExpCharSet.PROPERTY_UCN;
				default: __error();
			}
			set.addProperty(kind, 0, negate);
		}
	}

	@:noCompletion private function __parseEscape():RegExpNode
	{
		__pos++;
		if (__pos >= __end) __error();
		var c = __source[__pos];
		__pos++;
		var set = new RegExpCharSet();
		if (__escapeSet(c, set)) return __setNode(set);
		switch (c)
		{
			case "b".code:
				return Assert(RegExpProgram.ASSERT_WORD_BOUNDARY);
			case "B".code:
				return Assert(RegExpProgram.ASSERT_NOT_WORD_BOUNDARY);
			case "A".code:
				return Assert(RegExpProgram.ASSERT_SUBJECT_START);
			case "Z".code:
				return Assert(RegExpProgram.ASSERT_END_OR_FINAL_NEWLINE);
			case "z".code:
				return Assert(RegExpProgram.ASSERT_SUBJECT_END);
			case "G".code:
				return Assert(RegExpProgram.ASSERT_START_OFFSET);
			case "K".code:
				return Keep;
			case "R".code:
				return Newline;
			case "X".code:
				return Grapheme;
			case "N".code:
				// \N{name} is an error, but \N{2} repeats \N
				if (__peek() == "{".code && !__bracesAhead()) __error();
				return Any(false);
			case "C".code:
				// One code unit; Flash Player's code units are UTF-8 bytes, which RegExpSubject does not keep
				return Unit;
			case "g".code:
				return __parseGReference();
			case "k".code:
				var close = switch (__peek())
				{
					case "<".code: ">".code;
					case "'".code: "'".code;
					case "{".code: "}".code;
					default: __error();
				}
				__pos++;
				var name = __parseName(close);
				return BackRef(__backReference(-1, name), __options & CASELESS != 0);
			default:
		}
		if (c >= "1".code && c <= "9".code)
		{
			// A back-reference, or else an octal number or the digit itself, as PCRE2 decides it
			var start = __pos - 1;
			__pos = start;
			var number = __readNumber();
			if (number < 10 || c == "8".code || c == "9".code || number <= __groupCount)
			{
				return BackRef(__backReference(number, null), __options & CASELESS != 0);
			}
			__pos = start + 1;
		}
		var value = __escapeChar(c, false);
		if (value < 0) __error();
		return __literal(value);
	}

	@:noCompletion private function __parseGReference():RegExpNode
	{
		var c = __peek();
		if (c == "<".code || c == "'".code)
		{
			// \g<n> and \g'name': a subroutine call
			__pos++;
			var close = c == "<".code ? ">".code : "'".code;
			var sign = __peek();
			if (sign == "+".code || sign == "-".code || (sign >= "0".code && sign <= "9".code))
			{
				if (sign == "+".code || sign == "-".code) __pos++;
				var number = __readNumber();
				if (number < 0 || __peek() != close) __error();
				__pos++;
				// Group 0 is the whole pattern
				return Recurse(__relative(number, sign));
			}
			return Recurse(__reference(-1, __parseName(close)));
		}
		var braced = c == "{".code;
		if (braced) __pos++;
		var sign = __peek();
		if (sign == "+".code || sign == "-".code || (sign >= "0".code && sign <= "9".code))
		{
			if (sign == "+".code) __error();
			if (sign == "+".code || sign == "-".code) __pos++;
			var number = __readNumber();
			if (number < 0) __error();
			if (braced)
			{
				if (__peek() != "}".code) __error();
				__pos++;
			}
			if (number == 0) __error();
			var reference = __relative(number, sign);
			__markBackReference(reference);
			return BackRef(reference, __options & CASELESS != 0);
		}
		if (!braced) __error();
		return BackRef(__backReference(-1, __parseName("}".code)), __options & CASELESS != 0);
	}

	/**
		A reference by number, relative when `sign` is + or -.
	**/
	@:noCompletion private function __relative(number:Int, sign:Int):RegExpReference
	{
		if (sign == "-".code)
		{
			if (number == 0 || number > __groupCount) __error();
			return __reference(__groupCount - number + 1, null);
		}
		if (sign == "+".code)
		{
			if (number == 0) __error();
			return __reference(__groupCount + number, null);
		}
		return __reference(number, null);
	}

	/**
		A back-reference: one inside the group it refers to makes that group
		atomic, as in PCRE2.
	**/
	@:noCompletion private function __backReference(number:Int, name:String):RegExpReference
	{
		var reference = __reference(number, name);
		__markBackReference(reference);
		return reference;
	}

	@:noCompletion private function __markBackReference(reference:RegExpReference):Void
	{
		reference.openGroups = __openGroups.copy();
	}

	@:noCompletion private function __reference(number:Int, name:String):RegExpReference
	{
		var reference = new RegExpReference(number, name);
		__refs.push(reference);
		return reference;
	}

	/**
		Reads a group name up to its closing character. PCRE2 10.22 takes
		ASCII letters, digits and the underscore, not starting with a digit,
		at most 32 of them.
	**/
	@:noCompletion private function __parseName(close:Int):String
	{
		var buffer = new StringBuf();
		var count = 0;
		while (true)
		{
			var c = __peek();
			var word = (c >= "a".code && c <= "z".code) || (c >= "A".code && c <= "Z".code) || (c >= "0".code && c <= "9".code) || c == "_".code;
			if (!word) break;
			if (count == 0 && c >= "0".code && c <= "9".code) __error();
			buffer.addChar(c);
			count++;
			__pos++;
		}
		if (count == 0 || count > MAX_NAME || __peek() != close) __error();
		__pos++;
		return buffer.toString();
	}

	@:noCompletion private function __addName(name:String, group:Int):Void
	{
		for (i in 0...__names.length)
		{
			if (__names[i] == name)
			{
				if (__nameGroups[i] == group) return;
				if (__options & DUPNAMES == 0) __error();
			}
			else if (__nameGroups[i] == group)
			{
				// The groups that (?|...) gives one number must share one name
				__error();
			}
		}
		__names.push(name);
		__nameGroups.push(group);
	}

	@:noCompletion private function __parseGroup():RegExpNode
	{
		__pos++;
		if (__peek() == "*".code)
		{
			return __parseVerb();
		}
		if (__peek() != "?".code)
		{
			return __parseCapture(null);
		}
		__pos++;
		var c = __peek();
		switch (c)
		{
			case ":".code:
				__pos++;
				return __bracket(__parseBody(false));
			case "|".code:
				__pos++;
				return __bracket(__parseBody(true));
			case ">".code:
				__pos++;
				return Look(RegExpProgram.LOOK_ATOMIC, __parseBody(false));
			case "=".code:
				__pos++;
				return Look(RegExpProgram.LOOK_AHEAD, __parseAssertion());
			case "!".code:
				__pos++;
				return Look(RegExpProgram.LOOK_NOT_AHEAD, __parseAssertion());
			case "<".code:
				__pos++;
				if (__peek() == "=".code || __peek() == "!".code)
				{
					var negate = __peek() == "!".code;
					__pos++;
					return __parseBehind(negate);
				}
				return __parseCapture(__parseName(">".code));
			case "'".code:
				__pos++;
				return __parseCapture(__parseName("'".code));
			case "P".code:
				__pos++;
				var next = __peek();
				__pos++;
				if (next == "<".code) return __parseCapture(__parseName(">".code));
				if (next == "=".code) return BackRef(__backReference(-1, __parseName(")".code)), __options & CASELESS != 0);
				if (next == ">".code) return Recurse(__reference(-1, __parseName(")".code)));
				return __error();
			case "R".code:
				__pos++;
				if (__peek() != ")".code) __error();
				__pos++;
				return Recurse(__reference(0, null));
			case "&".code:
				__pos++;
				return Recurse(__reference(-1, __parseName(")".code)));
			case "(".code:
				return __parseConditional();
			case "C".code:
				__parseCallout();
				return null;
			default:
				if (c == "+".code || (c >= "0".code && c <= "9".code) || (c == "-".code && __peek(1) >= "0".code && __peek(1) <= "9".code))
				{
					if (c == "+".code || c == "-".code) __pos++;
					var number = __readNumber();
					if (number < 0 || __peek() != ")".code) __error();
					__pos++;
					return Recurse(__relative(number, c));
				}
				return __parseOptions();
		}
	}

	@:noCompletion private function __parseCallout():Void
	{
		// (?C), (?Cn) and (?C"text"): Flash Player sets no callout function, so they do nothing
		__pos++;
		var c = __peek();
		if (c >= "0".code && c <= "9".code)
		{
			if (__readNumber() > 255) __error();
		}
		else if (c != ")".code)
		{
			var close = switch (c)
			{
				case "`".code, "'".code, "\"".code, "^".code, "%".code, "#".code, "$".code: c;
				case "{".code: "}".code;
				default: __error();
			}
			__pos++;
			while (true)
			{
				if (__pos >= __end) __error();
				if (__source[__pos] == close)
				{
					if (__peek(1) == close)
					{
						__pos += 2;
						continue;
					}
					__pos++;
					break;
				}
				__pos++;
			}
		}
		if (__peek() != ")".code) __error();
		__pos++;
	}

	@:noCompletion private function __parseOptions():RegExpNode
	{
		var set = 0;
		var unset = 0;
		var negative = false;
		while (true)
		{
			var c = __peek();
			var flag = switch (c)
			{
				case "i".code: CASELESS;
				case "m".code: MULTILINE;
				case "s".code: DOTALL;
				case "x".code: EXTENDED;
				case "J".code: DUPNAMES;
				case "U".code: UNGREEDY;
				default: 0;
			}
			if (flag != 0)
			{
				if (negative)
				{
					unset |= flag;
				}
				else
				{
					set |= flag;
				}
				__pos++;
			}
			else if (c == "-".code)
			{
				negative = true;
				__pos++;
			}
			else
			{
				break;
			}
		}
		var options = (__options | set) & ~unset;
		if (__peek() == ")".code)
		{
			// The rest of the enclosing group, every later alternative included, takes the options
			__pos++;
			__options = options;
			return null;
		}
		if (__peek() != ":".code) __error();
		__pos++;
		var saved = __options;
		__options = options;
		var node = __parseAlternation(false);
		__close();
		__options = saved;
		return __bracket(node);
	}

	/**
		A group without a number: what a quantifier after it repeats, and what
		a lookbehind takes as one item, whatever is in it.
	**/
	@:noCompletion private static function __bracket(node:RegExpNode):RegExpNode
	{
		return switch (node)
		{
			case Char(_, _), Set(_), Any(_), Unit: node;
			default: Seq([node]);
		}
	}

	@:noCompletion private function __close():Void
	{
		if (__peek() != ")".code) __error();
		__pos++;
	}

	@:noCompletion private function __parseBody(branchReset:Bool):RegExpNode
	{
		var saved = __options;
		var node = __parseAlternation(branchReset);
		__close();
		__options = saved;
		return node;
	}

	@:noCompletion private function __parseCapture(name:String):RegExpNode
	{
		var group = ++__groupCount;
		if (group > MAX_GROUPS) __error();
		if (name != null) __addName(name, group);
		__openGroups.push(group);
		var body = __parseBody(false);
		__openGroups.pop();
		// With (?|...) several groups have one number, and a call goes to the first
		if (__groupNodes[group] == null) __groupNodes[group] = body;
		return Group(group, body);
	}

	/**
		The body of a lookahead or a lookbehind. An `(*ACCEPT)` in it may match
		an empty string in spite of `(*NOTEMPTY)`.
	**/
	@:noCompletion private function __parseAssertion():RegExpNode
	{
		__assertDepth++;
		var node = __parseBody(false);
		__assertDepth--;
		return node;
	}

	@:noCompletion private function __parseBehind(negate:Bool):RegExpNode
	{
		return switch (__parseAssertion())
		{
			case Alt(items, id): Behind(negate, items, id);
			case body: Behind(negate, [body], -1);
		}
	}

	@:noCompletion private function __parseVerb():RegExpNode
	{
		__pos++;
		var buffer = new StringBuf();
		while (__peek() >= "A".code && __peek() <= "Z".code || __peek() == "_".code)
		{
			buffer.addChar(__peek());
			__pos++;
		}
		var verb = buffer.toString();
		var name:String = null;
		if (__peek() == ":".code)
		{
			__pos++;
			var text = new StringBuf();
			var units = 0;
			while (__pos < __end && __source[__pos] != ")".code)
			{
				var c = __source[__pos];
				text.addChar(c);
				units += RegExpProgram.unitCount(c);
				__pos++;
			}
			if (units > MAX_MARK) __error();
			name = text.toString();
		}
		__close();
		// An empty name is no name, except for a mark, which needs one
		if (name == "" && verb != "MARK" && verb != "") name = null;
		switch (verb)
		{
			case "ACCEPT" if (name == null):
				// It closes every group around it, those outside an assertion too
				return Accept(__openGroups.copy(), __assertDepth > 0);
			case "FAIL", "F" if (name == null):
				return Fail;
			case "COMMIT" if (name == null):
				return Verb(RegExpProgram.VERB_COMMIT, 0);
			case "PRUNE":
				return Verb(RegExpProgram.VERB_PRUNE, 0);
			case "SKIP":
				return name == null ? Verb(RegExpProgram.VERB_SKIP, 0) : Verb(RegExpProgram.VERB_SKIP_NAME, __markName(name));
			case "THEN":
				var inner = __alternationStack[__alternationStack.length - 1];
				__thens.push(inner);
				return Verb(RegExpProgram.VERB_THEN, inner);
			case "MARK", "" if (name != null && name != ""):
				return Verb(RegExpProgram.VERB_MARK, __markName(name));
			default:
				return __error();
		}
	}

	@:noCompletion private function __markName(name:String):Int
	{
		var names = __program.markNames;
		var index = names.indexOf(name);
		if (index < 0)
		{
			names.push(name);
			index = names.length - 1;
		}
		return index;
	}

	@:noCompletion private function __parseConditional():RegExpNode
	{
		// At "(" after "(?"
		__pos++;
		var c = __peek();
		var condition:RegExpNode = null;
		var reference:RegExpReference = null;
		var callout = c == "?".code && __peek(1) == "C".code;
		if (callout)
		{
			// A callout may come before a condition that is an assertion
			__pos++;
			__parseCallout();
			if (!__startsWith("(?")) __error();
			__pos++;
			c = __peek();
		}
		if (c == "?".code && (__peek(1) == "=".code || __peek(1) == "!".code))
		{
			var kind = __peek(1) == "=".code ? RegExpProgram.LOOK_AHEAD : RegExpProgram.LOOK_NOT_AHEAD;
			__pos += 2;
			condition = Look(kind, __parseAssertion());
		}
		else if (c == "?".code && __peek(1) == "<".code && (__peek(2) == "=".code || __peek(2) == "!".code))
		{
			var negate = __peek(2) == "!".code;
			__pos += 3;
			condition = __parseBehind(negate);
		}
		else if (callout)
		{
			__error();
		}
		else if (c == "+".code || c == "-".code || __isDigit(c))
		{
			if (!__isDigit(c)) __pos++;
			var number = __readNumber();
			if (number <= 0) __error();
			__close();
			reference = __relative(number, c);
		}
		else if (c == "<".code || c == "'".code)
		{
			__pos++;
			reference = __reference(-1, __parseName(c == "<".code ? ">".code : "'".code));
			__close();
		}
		else if (c == "R".code && __peek(1) == "&".code)
		{
			__pos += 2;
			reference = __reference(-1, __parseName(")".code));
			reference.condition = RegExpProgram.COND_RECURSION_GROUP;
		}
		else if (__startsWith("VERSION=") || __startsWith("VERSION>"))
		{
			__pos += 7;
			reference = new RegExpReference(0, null);
			reference.condition = __parseVersion() ? RegExpProgram.COND_TRUE : RegExpProgram.COND_FALSE;
		}
		else
		{
			// A group's name, or else R, R and a number, or DEFINE, when no group has that name
			reference = __reference(-1, __parseName(")".code));
			reference.bare = true;
		}
		var saved = __options;
		var body = __parseAlternation(false, true);
		__close();
		__options = saved;
		var alternatives = switch (body)
		{
			case Alt(items, _): items;
			default: [body];
		}
		if (alternatives.length > 2) __error();
		var yes = alternatives[0];
		var no = alternatives.length > 1 ? alternatives[1] : Empty;
		if (condition != null) return CondLook(condition, yes, no);
		reference.branches = alternatives.length;
		return Cond(reference, yes, no);
	}

	/**
		Reads the rest of `(?(VERSION>=n.m)` after "VERSION", and says whether
		Flash Player's PCRE2, 10.22, meets it.
	**/
	@:noCompletion private function __parseVersion():Bool
	{
		var atLeast = __peek() == ">".code;
		if (atLeast) __pos++;
		if (__peek() != "=".code) __error();
		__pos++;
		var major = __readNumber();
		if (major < 0) __error();
		var minor = 0;
		if (__peek() == ".".code)
		{
			__pos++;
			minor = __readNumber();
			if (minor > 99) __error();
			// 10.2 is 10.20, and so is 10.02
			if (minor < 10) minor = minor < 0 ? 0 : minor * 10;
		}
		__close();
		if (major == 10) return atLeast ? minor <= 22 : minor == 22;
		return atLeast && major < 10;
	}

	/**
		What a bare name in `(?(name)` asks when no group has that name.
	**/
	@:noCompletion private static function __resolveCondition(reference:RegExpReference):Void
	{
		var name = reference.name;
		if (name == "DEFINE")
		{
			if (reference.branches > 1) __error();
			reference.condition = RegExpProgram.COND_FALSE;
			reference.define = true;
			return;
		}
		if (StringTools.fastCodeAt(name, 0) != "R".code) __error();
		var number = 0;
		for (i in 1...name.length)
		{
			var c = StringTools.fastCodeAt(name, i);
			if (!__isDigit(c) || number > 214748363) __error();
			number = number * 10 + c - "0".code;
		}
		// R0 is any recursion, as R alone is; PCRE2 does not check that the group of another number exists
		reference.condition = number == 0 ? RegExpProgram.COND_RECURSION : RegExpProgram.COND_RECURSION_GROUP;
		reference.groups.push(number);
	}

	@:noCompletion private function __parseClass():RegExpNode
	{
		// [[:<:]] and [[:>:]] are word boundaries
		if (__startsWith("[[:<:]]"))
		{
			__pos += 7;
			return Assert(RegExpProgram.ASSERT_WORD_START);
		}
		if (__startsWith("[[:>:]]"))
		{
			__pos += 7;
			return Assert(RegExpProgram.ASSERT_WORD_END);
		}
		// POSIX syntax outside a class is an error in PCRE2
		if ((__peek(1) == ":".code || __peek(1) == ".".code || __peek(1) == "=".code) && __posixAhead()) __error();
		__pos++;
		var set = new RegExpCharSet();
		if (__peek() == "^".code)
		{
			set.negated = true;
			__pos++;
		}
		var caseless = __options & CASELESS != 0;
		__classQuote = false;
		// PCRE2_ALLOW_EMPTY_CLASS: a ] straight away closes an empty class
		var token = __classToken(set);
		var items = 0;
		var single = -1;
		while (token != CLASS_END)
		{
			items++;
			if (token == CLASS_SET || token == CLASS_HYPHEN)
			{
				// A hyphen after a set such as \d, or with nothing before it, is a literal
				if (token == CLASS_HYPHEN)
				{
					set.addChar("-".code);
					single = "-".code;
				}
				token = __classToken(set);
				continue;
			}
			var low = __classChar;
			var high = low;
			token = __classToken(set);
			if (token == CLASS_HYPHEN)
			{
				token = __classToken(null);
				if (token == CLASS_END)
				{
					set.addChar("-".code);
					items++;
				}
				else
				{
					if (token != CLASS_CHAR || __classChar < low) __error();
					high = __classChar;
					token = __classToken(set);
				}
			}
			if (low == 0x0A || low == 0x0D || high == 0x0A || high == 0x0D) __program.hasCROrLF = true;
			set.addRange(low, high);
			if (caseless) set.addCaseless(low, high);
			if (low == high) single = low;
		}
		if (items == 0 && !set.negated) return Never;
		// PCRE2 takes a class of one character as that character, which __firstUnit() shows
		if (items == 1 && single >= 0 && !set.negated) return Char(single, caseless);
		return __setNode(set);
	}

	@:noCompletion private static inline var CLASS_END:Int = 0;
	@:noCompletion private static inline var CLASS_CHAR:Int = 1;
	@:noCompletion private static inline var CLASS_SET:Int = 2;
	@:noCompletion private static inline var CLASS_HYPHEN:Int = 3;

	@:noCompletion private var __classQuote:Bool;
	@:noCompletion private var __classChar:Int;

	/**
		Reads the next item of a class: CLASS_CHAR with the character in
		`__classChar`, CLASS_SET for an escape such as `\d` or a POSIX class,
		which it adds to `set`, CLASS_HYPHEN for a hyphen outside `\Q...\E`,
		or CLASS_END after the closing bracket. With a null `set` (the end of
		a range), a set is an error. `\E` and `\Q` are skipped, and inside
		`\Q...\E` every character is itself.
	**/
	@:noCompletion private function __classToken(set:RegExpCharSet):Int
	{
		while (true)
		{
			if (__pos >= __end) __error();
			var c = __source[__pos];
			if (c == "\\".code && __peek(1) == "E".code)
			{
				__classQuote = false;
				__pos += 2;
				continue;
			}
			if (__classQuote)
			{
				__pos++;
				__classChar = c;
				return CLASS_CHAR;
			}
			if (c == "\\".code && __peek(1) == "Q".code)
			{
				__classQuote = true;
				__pos += 2;
				continue;
			}
			if (c == "]".code)
			{
				__pos++;
				return CLASS_END;
			}
			if (c == "-".code)
			{
				// At the end of a range a hyphen is itself, as in [%--]
				__pos++;
				if (set == null)
				{
					__classChar = c;
					return CLASS_CHAR;
				}
				return CLASS_HYPHEN;
			}
			if (c == "[".code && (__peek(1) == ":".code || __peek(1) == ".".code || __peek(1) == "=".code) && __posixAhead())
			{
				if (set == null) __error();
				__parsePosix(set, __options & CASELESS != 0);
				return CLASS_SET;
			}
			__pos++;
			if (c != "\\".code)
			{
				__classChar = c;
				return CLASS_CHAR;
			}
			if (__pos >= __end) __error();
			var e = __source[__pos];
			__pos++;
			if (set != null && __escapeSet(e, set)) return CLASS_SET;
			switch (e)
			{
				case "d".code, "D".code, "w".code, "W".code, "s".code, "S".code, "h".code, "H".code, "v".code, "V".code, "p".code, "P".code:
					return __error();
				case "N".code, "R".code, "X".code, "B".code, "A".code, "Z".code, "z".code, "G".code, "K".code, "k".code, "C".code:
					return __error();
				default:
			}
			var value = __escapeChar(e, true);
			if (value < 0) __error();
			__classChar = value;
			return CLASS_CHAR;
		}
	}

	/**
		Whether a `[:`, `[.` or `[=` at the position starts POSIX syntax: its
		terminator (`:]`, `.]` or `=]`) comes before any other `]`.
	**/
	@:noCompletion private function __posixAhead():Bool
	{
		var terminator = __peek(1);
		var i = 2;
		while (__pos + i < __end)
		{
			var c = __source[__pos + i];
			// PCRE2 looks for the end of the POSIX syntax up to a NUL
			if (c == 0) return false;
			if (c == "\\".code && (__peek(i + 1) == "]".code || __peek(i + 1) == "\\".code))
			{
				i += 2;
				continue;
			}
			if (c == "[".code && __peek(i + 1) == terminator) return false;
			if (c == "]".code) return false;
			if (c == terminator && __peek(i + 1) == "]".code) return true;
			i++;
		}
		return false;
	}

	@:noCompletion private function __parsePosix(set:RegExpCharSet, caseless:Bool):Void
	{
		var terminator = __peek(1);
		if (terminator != ":".code) __error();
		__pos += 2;
		var negate = false;
		if (__peek() == "^".code)
		{
			negate = true;
			__pos++;
		}
		var buffer = new StringBuf();
		while (__peek() != ":".code)
		{
			buffer.addChar(__peek());
			__pos++;
		}
		__pos += 2;
		var name = buffer.toString();
		// With caseless matching, lower and upper become alpha, as in PCRE2
		if (caseless && (name == "lower" || name == "upper")) name = "alpha";
		switch (name)
		{
			case "alpha":
				set.addProperty(RegExpCharSet.PROPERTY_GENERAL, RegExpCharSet.GENERAL_L, negate);
			case "lower":
				set.addProperty(RegExpCharSet.PROPERTY_CATEGORY, RegExpUnicode.LL, negate);
			case "upper":
				set.addProperty(RegExpCharSet.PROPERTY_CATEGORY, RegExpUnicode.LU, negate);
			case "alnum":
				set.addProperty(RegExpCharSet.PROPERTY_ALNUM, 0, negate);
			case "blank":
				set.addProperty(RegExpCharSet.PROPERTY_HSPACE, 0, negate);
			case "cntrl":
				set.addProperty(RegExpCharSet.PROPERTY_CATEGORY, RegExpUnicode.CC, negate);
			case "digit":
				set.addProperty(RegExpCharSet.PROPERTY_CATEGORY, RegExpUnicode.ND, negate);
			case "graph":
				set.addProperty(RegExpCharSet.PROPERTY_GRAPH, 0, negate);
			case "print":
				set.addProperty(RegExpCharSet.PROPERTY_PRINT, 0, negate);
			case "punct":
				set.addProperty(RegExpCharSet.PROPERTY_PUNCT, 0, negate);
			case "space":
				set.addProperty(RegExpCharSet.PROPERTY_SPACE, 0, negate);
			case "word":
				set.addProperty(RegExpCharSet.PROPERTY_WORD, 0, negate);
			case "ascii", "xdigit":
				var part = new RegExpCharSet();
				if (name == "ascii")
				{
					part.addRange(0, 127);
				}
				else
				{
					part.addRange("0".code, "9".code);
					part.addRange("A".code, "F".code);
					part.addRange("a".code, "f".code);
				}
				if (negate)
				{
					// Everything outside the part
					var outside = new RegExpCharSet();
					var low = 0;
					var bounds = name == "ascii" ? [0, 127] : ["0".code, "9".code, "A".code, "F".code, "a".code, "f".code];
					var i = 0;
					while (i < bounds.length)
					{
						if (bounds[i] > low) outside.addRange(low, bounds[i] - 1);
						low = bounds[i + 1] + 1;
						i += 2;
					}
					outside.addRange(low, 0x10FFFF);
					set.addSet(outside);
				}
				else
				{
					set.addSet(part);
				}
			default:
				__error();
		}
	}

	// After parsing

	@:noCompletion private function __resolve():Void
	{
		for (reference in __refs)
		{
			if (reference.name != null)
			{
				for (i in 0...__names.length)
				{
					if (__names[i] == reference.name) reference.groups.push(__nameGroups[i]);
				}
				if (reference.groups.length == 0)
				{
					if (!reference.bare) __error();
					__resolveCondition(reference);
				}
			}
			else
			{
				if (reference.number > __groupCount) __error();
				reference.groups.push(reference.number);
			}
			if (reference.openGroups != null)
			{
				for (group in reference.groups)
				{
					if (reference.openGroups.indexOf(group) >= 0) __atomicGroups[group] = true;
				}
			}
		}
	}

	/**
		PCRE2's "first code unit": the UTF-8 byte every match starts with, plus
		0x100 when it is to be matched without case. Flash Player's engine
		starts a match only where the subject has that byte, which shows when a
		verb such as `(*COMMIT)` comes first. FIRST_NONE when there is no one
		byte, and FIRST_OPEN when the node leaves it to what comes after it.
	**/
	@:noCompletion private static function __firstUnit(node:RegExpNode):Int
	{
		return switch (node)
		{
			case Char(c, caseless):
				if (!caseless)
				{
					RegExpProgram.leadUnit(c);
				}
				else
				{
					// Not a character of several bytes, nor k and s, which have more than one other case
					var set = RegExpUnicode.caseSet(c);
					c > 0x7F || (set != null && set.length > 2) ? FIRST_NONE : c + 0x100;
				}
			case Seq(items):
				var first = FIRST_OPEN;
				for (item in items)
				{
					if (first == FIRST_OPEN) first = __firstUnit(item);
				}
				first;
			case Alt(items, _):
				var first = __firstUnit(items[0]);
				for (item in items)
				{
					if (__firstUnit(item) != first) first = FIRST_NONE;
				}
				first;
			case Group(_, body), Look(RegExpProgram.LOOK_ATOMIC, body):
				__firstUnit(body);
			case Repeat(body, min, _, _):
				var first = __firstUnit(body);
				min == 0 && first != FIRST_OPEN ? FIRST_NONE : first;
			case Cond(reference, yes, no):
				reference.define ? FIRST_OPEN : __firstUnitOf(yes, no);
			case CondLook(_, yes, no):
				__firstUnitOf(yes, no);
			case Assert(kind):
				kind == RegExpProgram.ASSERT_LINE_START ? FIRST_NONE : FIRST_OPEN;
			case Empty, Look(_, _), Behind(_, _, _), Keep, Verb(_, _), Fail:
				FIRST_OPEN;
			default:
				FIRST_NONE;
		}
	}

	@:noCompletion private static function __firstUnitOf(yes:RegExpNode, no:RegExpNode):Int
	{
		return no.match(Empty) ? FIRST_NONE : __firstUnit(Alt([yes, no], -1));
	}

	/**
		Whether every match is tried at the start offset alone, as PCRE2 tells
		it from the pattern.
	**/
	@:noCompletion private static function __isAnchored(node:RegExpNode):Bool
	{
		return switch (node)
		{
			case Assert(kind): kind == RegExpProgram.ASSERT_SUBJECT_START || kind == RegExpProgram.ASSERT_START_OFFSET;
			case Seq(items): items.length > 0 && __isAnchored(items[0]);
			case Alt(items, _):
				var all = true;
				for (item in items)
				{
					if (!__isAnchored(item)) all = false;
				}
				all;
			case Group(_, body): __isAnchored(body);
			case Look(kind, body): kind != RegExpProgram.LOOK_NOT_AHEAD && __isAnchored(body);
			default: false;
		}
	}

	/**
		The fixed length of what a node matches, in code points, or -1 when
		it may vary or PCRE2 does not take it inside a lookbehind.
	**/
	@:noCompletion private function __fixedLength(node:RegExpNode):Int
	{
		return switch (node)
		{
			case Char(_, _), Set(_), Any(_): 1;
			case Seq(items):
				var total = 0;
				for (item in items)
				{
					// PCRE2 measures up to an (*ACCEPT)
					if (item.match(Accept(_, _))) break;
					var length = __fixedLength(item);
					if (length < 0) return -1;
					total += length;
				}
				total;
			case Alt(items, _):
				var length = __fixedLength(items[0]);
				for (item in items)
				{
					if (__fixedLength(item) != length) return -1;
					// ...and looks at no alternative after the one with the (*ACCEPT)
					if (__hasAccept(item)) break;
				}
				length;
			case Group(_, body), Look(RegExpProgram.LOOK_ATOMIC, body): __fixedLength(body);
			case Empty, Assert(_), Look(_, _), Behind(_, _, _), Keep, Verb(_, _), Accept(_, _), Fail, Never: 0;
			case Repeat(body, min, max, _):
				var length = __fixedLength(body);
				(length < 0 || min != max) ? -1 : length * min;
			case Cond(_, yes, no), CondLook(_, yes, no): __fixedLength(no.match(Empty) ? yes : Alt([yes, no], -1));
			case Recurse(reference):
				// A call of a group from inside itself has no fixed length
				var group = reference.groups[0];
				if (__emitting.indexOf(group) >= 0) return -1;
				__emitting.push(group);
				var length = __fixedLength(__groupNodes[group]);
				__emitting.pop();
				length;
			default: -1;
		}
	}

	@:noCompletion private static function __hasAccept(node:RegExpNode):Bool
	{
		return switch (node)
		{
			case Accept(_, _): true;
			case Seq(items):
				for (item in items)
				{
					if (item.match(Accept(_, _))) return true;
				}
				false;
			default: false;
		}
	}

	@:noCompletion private static function __canBeEmpty(node:RegExpNode):Bool
	{
		return switch (node)
		{
			case Char(_, _), Set(_), Any(_), Unit, Newline, Grapheme, Fail, Never: false;
			case Seq(items):
				for (item in items)
				{
					if (!__canBeEmpty(item)) return false;
				}
				true;
			case Alt(items, _):
				for (item in items)
				{
					if (__canBeEmpty(item)) return true;
				}
				false;
			case Group(_, body): __canBeEmpty(body);
			case Look(kind, body): kind != RegExpProgram.LOOK_ATOMIC || __canBeEmpty(body);
			case Repeat(body, min, _, _): min == 0 || __canBeEmpty(body);
			default: true;
		}
	}

	// Emitting

	@:noCompletion private function __emit(node:RegExpNode):Void
	{
		var code = __program.code;
		if (code.length > MAX_CODE) __error();
		switch (node)
		{
			case Empty:
			case Char(c, caseless):
				if (caseless && RegExpUnicode.caseSet(c) != null)
				{
					code.push(RegExpProgram.OP_CHARI);
					code.push(RegExpUnicode.fold(c));
				}
				else
				{
					code.push(RegExpProgram.OP_CHAR);
					code.push(c);
				}
			case Set(index):
				code.push(RegExpProgram.OP_SET);
				code.push(index);
			case Any(dotall):
				code.push(dotall ? RegExpProgram.OP_ALL : RegExpProgram.OP_ANY);
				code.push(0);
			case Unit:
				code.push(RegExpProgram.OP_ALL);
				code.push(0);
			case Seq(items):
				for (item in items)
				{
					__emit(item);
				}
			case Alt(items, id):
				// An alternation that a (*THEN) goes to marks where it starts and tags its choices
				var then = __thenTargets.indexOf(id) >= 0;
				if (then)
				{
					code.push(RegExpProgram.OP_ALT_START);
					code.push(id);
				}
				var jumps = [];
				for (i in 0...items.length - 1)
				{
					var split = code.length;
					code.push(then ? RegExpProgram.OP_SPLIT_ALT : RegExpProgram.OP_SPLIT);
					code.push(split + (then ? 4 : 3));
					code.push(0);
					if (then) code.push(id);
					__emit(items[i]);
					jumps.push(code.length);
					code.push(RegExpProgram.OP_JUMP);
					code.push(0);
					code[split + 2] = code.length;
				}
				__emit(items[items.length - 1]);
				for (jump in jumps)
				{
					code[jump + 1] = code.length;
				}
			case Group(group, body) if (__atomicGroups[group] == true && !__inAtomic):
				// A group that holds a back-reference to itself is atomic, as in PCRE2
				__inAtomic = true;
				__emit(Look(RegExpProgram.LOOK_ATOMIC, node));
				__inAtomic = false;
			case Group(group, body):
				__inAtomic = false;
				if (__program.groupStarts[group] < 0)
				{
					__program.groupStarts[group] = code.length;
					__program.groupAlternations[group] = __alternationOf(body);
				}
				code.push(RegExpProgram.OP_OPEN);
				code.push(group);
				__emitting.push(group);
				__emit(body);
				__emitting.pop();
				code.push(RegExpProgram.OP_CLOSE);
				code.push(group);
			case Look(kind, body):
				var at = code.length;
				code.push(RegExpProgram.OP_LOOK);
				code.push(kind);
				code.push(0);
				code.push(-1);
				__emit(body);
				code.push(RegExpProgram.OP_MATCH);
				code[at + 2] = code.length;
			case Behind(negate, alternatives, id):
				__emitBehind(negate, alternatives, id);
			case Repeat(body, min, max, kind):
				__emitRepeat(body, min, max, kind);
			case BackRef(reference, caseless):
				code.push(RegExpProgram.OP_BACKREF);
				code.push(caseless ? 1 : 0);
				code.push(reference.groups.length);
				for (group in reference.groups)
				{
					code.push(group);
				}
			case Assert(kind):
				code.push(RegExpProgram.OP_ASSERT);
				code.push(kind);
			case Recurse(reference):
				code.push(RegExpProgram.OP_RECURSE);
				code.push(reference.groups[0]);
			case Cond(reference, yes, no):
				var at = code.length;
				code.push(RegExpProgram.OP_COND);
				code.push(reference.condition);
				code.push(0);
				code.push(reference.groups.length);
				for (group in reference.groups)
				{
					code.push(group);
				}
				__emit(yes);
				var jump = code.length;
				code.push(RegExpProgram.OP_JUMP);
				code.push(0);
				code[at + 2] = code.length;
				__emit(no);
				code[jump + 1] = code.length;
			case CondLook(condition, yes, no):
				var at = code.length;
				// The assertion's "otherwise" operand sends a failed condition to the second branch
				__emit(condition);
				var otherwise = at + (code[at] == RegExpProgram.OP_LOOKBEHIND ? 4 : 3);
				__emit(yes);
				var jump = code.length;
				code.push(RegExpProgram.OP_JUMP);
				code.push(0);
				code[otherwise] = code.length;
				__emit(no);
				code[jump + 1] = code.length;
			case Verb(kind, value):
				code.push(RegExpProgram.OP_VERB);
				code.push(kind);
				code.push(kind == RegExpProgram.VERB_THEN ? __thenTarget(value) : value);
			case Accept(groups, inAssertion):
				code.push(RegExpProgram.OP_ACCEPT);
				code.push(inAssertion ? 1 : 0);
				code.push(groups.length);
				for (group in groups)
				{
					code.push(group);
				}
			case Fail, Never:
				code.push(RegExpProgram.OP_FAIL);
			case Keep:
				code.push(RegExpProgram.OP_KEEP);
				code.push(0);
			case Newline:
				code.push(RegExpProgram.OP_NEWLINE);
				code.push(0);
			case Grapheme:
				code.push(RegExpProgram.OP_GRAPHEME);
				code.push(0);
		}
	}

	/**
		The alternation a (*THEN) goes to: the innermost one around it with
		more than one alternative, or -1 when there is none.
	**/
	@:noCompletion private function __thenTarget(id:Int):Int
	{
		while (id >= 0 && !__alternationMulti[id])
		{
			id = __alternationParents[id];
		}
		return id;
	}

	@:noCompletion private static function __alternationOf(body:RegExpNode):Int
	{
		return switch (body)
		{
			case Alt(_, id): id;
			default: -1;
		}
	}

	@:noCompletion private function __emitBehind(negate:Bool, alternatives:Array<RegExpNode>, id:Int):Void
	{
		var code = __program.code;
		var at = code.length;
		code.push(RegExpProgram.OP_LOOKBEHIND);
		code.push(negate ? 1 : 0);
		code.push(alternatives.length);
		code.push(0);
		code.push(-1);
		code.push(id);
		for (alternative in alternatives)
		{
			var length = __fixedLength(alternative);
			if (length < 0) __error();
			code.push(length);
			code.push(0);
		}
		for (i in 0...alternatives.length)
		{
			code[at + 7 + 2 * i] = code.length;
			__emit(alternatives[i]);
			code.push(RegExpProgram.OP_MATCH);
		}
		code[at + 3] = code.length;
	}

	@:noCompletion private function __emitRepeat(body:RegExpNode, min:Int, max:Int, kind:Int):Void
	{
		var code = __program.code;
		var single = switch (body)
		{
			case Char(_, _), Set(_), Any(_), Unit: true;
			default: false;
		}
		if (single)
		{
			code.push(RegExpProgram.OP_REPEAT);
			code.push(kind);
			code.push(min);
			code.push(max);
			__emit(body);
			return;
		}
		if (max == 0)
		{
			// Jumped over, but there for a call of a group in it
			var jump = code.length;
			code.push(RegExpProgram.OP_JUMP);
			code.push(0);
			__emit(body);
			code[jump + 1] = code.length;
			return;
		}
		if (kind == RegExpProgram.REPEAT_POSSESSIVE)
		{
			__emit(Look(RegExpProgram.LOOK_ATOMIC, Repeat(body, min, max, RegExpProgram.REPEAT_GREEDY)));
			return;
		}
		var lazy = kind == RegExpProgram.REPEAT_LAZY;
		if (max < 0)
		{
			// min copies, the last of them looping, as PCRE2's KETRMAX: an iteration that matches nothing ends the loop
			for (i in 1...min)
			{
				__emit(body);
			}
			var split = -1;
			if (min == 0)
			{
				split = code.length;
				code.push(RegExpProgram.OP_SPLIT);
				code.push(0);
				code.push(0);
			}
			var loop = code.length;
			var empty = __canBeEmpty(body);
			var register = -1;
			if (empty)
			{
				register = __program.registerCount++;
				code.push(RegExpProgram.OP_MARK);
				code.push(register);
			}
			__emit(body);
			var check = -1;
			if (empty)
			{
				check = code.length;
				code.push(RegExpProgram.OP_IF_EMPTY);
				code.push(register);
				code.push(0);
			}
			var back = code.length;
			code.push(RegExpProgram.OP_SPLIT);
			code.push(0);
			code.push(0);
			var exit = code.length;
			code[back + 1] = lazy ? exit : loop;
			code[back + 2] = lazy ? loop : exit;
			if (split >= 0)
			{
				code[split + 1] = lazy ? exit : loop;
				code[split + 2] = lazy ? loop : exit;
			}
			if (check >= 0) code[check + 2] = exit;
		}
		else
		{
			// min copies, then max - min copies each tried only after the one before matched
			for (i in 0...min)
			{
				__emit(body);
			}
			var splits = [];
			for (i in min...max)
			{
				var split = code.length;
				splits.push(split);
				code.push(RegExpProgram.OP_SPLIT);
				code.push(0);
				code.push(0);
				__emit(body);
				code[split + (lazy ? 2 : 1)] = split + 3;
				if (code.length > MAX_CODE) __error();
			}
			var exit = code.length;
			for (split in splits)
			{
				code[split + (lazy ? 1 : 2)] = exit;
			}
		}
	}
}

@:noCompletion private class RegExpCompileError
{
	public function new() {}
}

/**
	A reference to a group, by number or by name, resolved to its group
	numbers when the whole pattern has been read.
**/
@:noCompletion private class RegExpReference
{
	public var number:Int;
	public var name:String;
	public var groups:Array<Int>;
	public var openGroups:Array<Int>;

	/** What a conditional group asks of the groups, a RegExpProgram.COND_ value. **/
	public var condition:Int;

	/** The name follows `(?(` directly, and may stand for something other than a group. **/
	public var bare:Bool;

	/** The condition is `(?(DEFINE)`. **/
	public var define:Bool;

	/** How many branches the conditional group has. **/
	public var branches:Int;

	public function new(number:Int, name:String)
	{
		this.number = number;
		this.name = name;
		groups = [];
		condition = RegExpProgram.COND_GROUP;
		bare = false;
		define = false;
		branches = 0;
	}
}

@:noCompletion private enum RegExpNode
{
	Empty;
	Char(c:Int, caseless:Bool);
	Set(index:Int);
	Any(dotall:Bool);
	Unit;
	Seq(items:Array<RegExpNode>);
	Alt(items:Array<RegExpNode>, id:Int);
	Group(group:Int, body:RegExpNode);
	Look(kind:Int, body:RegExpNode);
	Behind(negate:Bool, alternatives:Array<RegExpNode>, id:Int);
	Repeat(body:RegExpNode, min:Int, max:Int, kind:Int);
	BackRef(reference:RegExpReference, caseless:Bool);
	Assert(kind:Int);
	Recurse(reference:RegExpReference);
	Cond(reference:RegExpReference, yes:RegExpNode, no:RegExpNode);
	CondLook(condition:RegExpNode, yes:RegExpNode, no:RegExpNode);
	Verb(kind:Int, value:Int);
	Accept(groups:Array<Int>, inAssertion:Bool);
	Fail;
	Never;
	Keep;
	Newline;
	Grapheme;
}
