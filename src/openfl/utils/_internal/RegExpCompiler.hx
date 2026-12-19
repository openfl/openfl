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
	@:noCompletion private var __program:RegExpProgram;
	@:noCompletion private var __atomicGroups:Map<Int, Bool>;
	@:noCompletion private var __alternationParents:Array<Int>;
	@:noCompletion private var __alternationMulti:Array<Bool>;
	@:noCompletion private var __alternationStack:Array<Int>;
	@:noCompletion private var __thens:Array<Int>;
	@:noCompletion private var __thenTargets:Array<Int>;
	@:noCompletion private var __inAtomic:Bool;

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
		__atomicGroups = new Map();
		__alternationParents = [];
		__alternationMulti = [];
		__alternationStack = [];
		__thens = [];
		__thenTargets = [];
		__inAtomic = false;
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
		if (__isAnchored(node)) program.anchored = true;
		program.firstChar = __firstChar(node);
		program.groupCount = __groupCount;
		for (i in 0...__groupCount + 1)
		{
			program.groupStarts.push(i == 0 ? 0 : -1);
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
						var value = __readNumber();
						if (value < 0 || __peek() != ")".code) __error();
						__pos++;
						if (item == "LIMIT_MATCH=" && value < program.matchLimit) program.matchLimit = value;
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

	@:noCompletion private function __readNumber():Int
	{
		var value = -1;
		while (__peek() >= "0".code && __peek() <= "9".code)
		{
			value = (value < 0 ? 0 : value) * 10 + __peek() - "0".code;
			if (value > 0x7FFFFFF) __error();
			__pos++;
		}
		return value;
	}

	@:noCompletion private function __isNewlineChar(c:Int):Bool
	{
		return switch (__program.newline)
		{
			case RegExpProgram.NEWLINE_CR: c == 0x0D;
			case RegExpProgram.NEWLINE_LF: c == 0x0A;
			case RegExpProgram.NEWLINE_CRLF: c == 0x0A;
			case RegExpProgram.NEWLINE_ANYCRLF: c == 0x0A || c == 0x0D;
			default: (c >= 0x0A && c <= 0x0D) || c == 0x85 || c == 0x2028 || c == 0x2029;
		}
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
				if (c == 0x20 || c == 0x09 || c == 0x0A || c == 0x0B || c == 0x0C || c == 0x0D)
				{
					__pos++;
					continue;
				}
				if (c == "#".code)
				{
					// A comment runs to a newline, which goes with it
					while (__pos < __end && !__isNewlineChar(__source[__pos]))
					{
						__pos++;
					}
					if (__pos < __end)
					{
						var crlf = __source[__pos] == 0x0D && __peek(1) == 0x0A && __program.newline != RegExpProgram.NEWLINE_CR;
						__pos += crlf ? 2 : 1;
					}
					continue;
				}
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
		if (__inQuote || __pos >= __end) return false;
		var c = __source[__pos];
		return c == "*".code || c == "+".code || c == "?".code || (c == "{".code && __braces(false) != null);
	}

	/**
		Reads `{n}`, `{n,}` or `{n,m}` at the position, and moves past it when
		`consume` is set. Null when the text there is not a quantifier, which
		makes the brace a literal.
	**/
	@:noCompletion private function __braces(consume:Bool):Array<Int>
	{
		var start = __pos;
		__pos++;
		var min = __readNumber();
		var max = min;
		var result:Array<Int> = null;
		if (min >= 0)
		{
			if (__peek() == "}".code)
			{
				__pos++;
				result = [min, max];
			}
			else if (__peek() == ",".code)
			{
				__pos++;
				if (__peek() == "}".code)
				{
					__pos++;
					result = [min, -1];
				}
				else
				{
					max = __readNumber();
					if (max >= 0 && __peek() == "}".code)
					{
						__pos++;
						result = [min, max];
					}
				}
			}
		}
		if (result != null && consume)
		{
			if (result[0] > MAX_REPEAT || result[1] > MAX_REPEAT) __error();
			if (result[1] >= 0 && result[1] < result[0]) __error();
		}
		if (!consume || result == null) __pos = start;
		return result;
	}

	@:noCompletion private function __parseQuantifier(atom:RegExpNode):RegExpNode
	{
		__skipNoise();
		if (!__quantifierAhead()) return atom;
		var c = __source[__pos];
		var min = 0;
		var max = -1;
		if (c == "{".code)
		{
			var range = __braces(true);
			min = range[0];
			max = range[1];
		}
		else
		{
			__pos++;
			if (c == "+".code) min = 1;
			if (c == "?".code) max = 1;
		}
		switch (atom)
		{
			case Assert(_), Keep, Verb(_, _), Accept(_), Fail:
				__error();
			default:
		}
		__skipNoise();
		var kind = RegExpProgram.REPEAT_GREEDY;
		if (!__inQuote && __peek() == "?".code)
		{
			__pos++;
			kind = RegExpProgram.REPEAT_LAZY;
		}
		else if (!__inQuote && __peek() == "+".code)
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
		switch (atom)
		{
			case Look(look, _) if (look != RegExpProgram.LOOK_ATOMIC):
				// PCRE2 repeats an assertion at most once
				return max == 0 ? Empty : min == 0 ? Repeat(atom, 0, 1, RegExpProgram.REPEAT_GREEDY) : atom;
			case Behind(_, _):
				return max == 0 ? Empty : min == 0 ? Repeat(atom, 0, 1, RegExpProgram.REPEAT_GREEDY) : atom;
			default:
		}
		return Repeat(atom, min, max, kind);
	}

	@:noCompletion private function __literal(c:Int):RegExpNode
	{
		if (c == 0x0D || c == 0x0A) __program.hasCROrLF = true;
		var caseless = __options & CASELESS != 0 && RegExpUnicode.caseSet(c) != null;
		return Char(c, caseless);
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
			case "*".code, "+".code, "?".code:
				return __error();
			case "{".code:
				if (__braces(false) != null) __error();
				__pos++;
				return __literal(c);
			default:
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
				if (next < 0 || next > 127) __error();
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
				if (__peek() == "{".code) __error();
				return Any(false);
			case "C".code:
				// One code unit; Flash Player's code units are UTF-8 bytes, which RegExpSubject does not keep
				return Any(true);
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
		if (number == 0) __error();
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
		reference.openGroups = [for (group in __openGroups) if (group > 0) group];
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
				return __parseBody(false);
			case "|".code:
				__pos++;
				return __parseBody(true);
			case ">".code:
				__pos++;
				return Look(RegExpProgram.LOOK_ATOMIC, __parseBoundary());
			case "=".code:
				__pos++;
				return Look(RegExpProgram.LOOK_AHEAD, __parseBoundary());
			case "!".code:
				__pos++;
				return Look(RegExpProgram.LOOK_NOT_AHEAD, __parseBoundary());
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
					if (c != "+".code && c != "-".code && number == 0) return Recurse(__reference(0, null));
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
			else if (c == "-".code && !negative)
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
		return node;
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

	/**
		The body of an atomic group or an assertion: what is inside is a
		nested run, which `(*ACCEPT)` ends.
	**/
	@:noCompletion private function __parseBoundary():RegExpNode
	{
		__openGroups.push(-1);
		__alternationStack.push(-1);
		var node = __parseBody(false);
		__alternationStack.pop();
		__openGroups.pop();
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
		return Group(group, body);
	}

	@:noCompletion private function __parseBehind(negate:Bool):RegExpNode
	{
		var body = __parseBoundary();
		var alternatives = switch (body)
		{
			case Alt(items, _): items;
			default: [body];
		}
		for (alternative in alternatives)
		{
			if (__fixedLength(alternative) < 0) __error();
		}
		return Behind(negate, Alt(alternatives, -1));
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
			while (__pos < __end && __source[__pos] != ")".code)
			{
				text.addChar(__source[__pos]);
				__pos++;
			}
			name = text.toString();
		}
		__close();
		// An empty name is no name, except for a mark, which needs one
		if (name == "" && verb != "MARK" && verb != "") name = null;
		switch (verb)
		{
			case "ACCEPT" if (name == null):
				var groups = [];
				var i = __openGroups.length - 1;
				while (i >= 0 && __openGroups[i] >= 0)
				{
					groups.push(__openGroups[i]);
					i--;
				}
				return Accept(groups);
			case "FAIL", "F" if (name == null):
				return Fail;
			case "COMMIT" if (name == null):
				return Verb(RegExpProgram.VERB_COMMIT, 0);
			case "PRUNE":
				return Verb(RegExpProgram.VERB_PRUNE, 0);
			case "SKIP":
				return name == null ? Verb(RegExpProgram.VERB_SKIP, 0) : Verb(RegExpProgram.VERB_SKIP_NAME, __markName(name));
			case "THEN":
				var stack = __alternationStack;
				var inner = stack.length > 0 ? stack[stack.length - 1] : -1;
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
		var kind = -1;
		var define = false;
		var reference:RegExpReference = null;
		if (c == "?".code && (__peek(1) == "=".code || __peek(1) == "!".code || (__peek(1) == "<".code && (__peek(2) == "=".code
			|| __peek(2) == "!".code))))
		{
			__pos++;
			var next = __peek();
			__pos++;
			if (next == "<".code)
			{
				var negate = __peek() == "!".code;
				__pos++;
				condition = __parseBehind(negate);
			}
			else
			{
				condition = Look(next == "=".code ? RegExpProgram.LOOK_AHEAD : RegExpProgram.LOOK_NOT_AHEAD, __parseBoundary());
			}
		}
		else if (c == "+".code || c == "-".code || (c >= "0".code && c <= "9".code))
		{
			if (c == "+".code || c == "-".code) __pos++;
			var number = __readNumber();
			if (number < 0) __error();
			__close();
			kind = RegExpProgram.COND_GROUP;
			reference = __relative(number, (c == "+".code || c == "-".code) ? c : 0);
		}
		else if (c == "<".code || c == "'".code)
		{
			__pos++;
			var name = __parseName(c == "<".code ? ">".code : "'".code);
			__close();
			kind = RegExpProgram.COND_GROUP;
			reference = __reference(-1, name);
		}
		else if (c == "R".code)
		{
			__pos++;
			if (__peek() == ")".code)
			{
				__pos++;
				kind = RegExpProgram.COND_RECURSION;
			}
			else if (__peek() == "&".code)
			{
				__pos++;
				kind = RegExpProgram.COND_RECURSION_GROUP;
				reference = __reference(-1, __parseName(")".code));
			}
			else
			{
				// PCRE2 does not check that the group of (?(Rn) exists
				var number = __readNumber();
				if (number < 0) __error();
				__close();
				kind = RegExpProgram.COND_RECURSION_GROUP;
				reference = new RegExpReference(number, null);
				reference.groups.push(number);
			}
		}
		else if (__startsWith("DEFINE)"))
		{
			__pos += 7;
			kind = RegExpProgram.COND_FALSE;
			define = true;
		}
		else if (__startsWith("VERSION"))
		{
			__pos += 7;
			var atLeast = false;
			if (__peek() == ">".code)
			{
				atLeast = true;
				__pos++;
			}
			if (__peek() != "=".code) __error();
			__pos++;
			var major = __readNumber();
			var minor = 0;
			if (major < 0) __error();
			if (__peek() == ".".code)
			{
				// A missing minor version is 0
				__pos++;
				var start = __pos;
				minor = __readNumber();
				if (minor < 0) minor = 0;
				if (__pos - start > 2) __error();
				if (__pos - start == 1) minor *= 10;
			}
			__close();
			// Flash Player's PCRE2 is 10.22
			var version = 10 * 100 + 22;
			var asked = major * 100 + minor;
			kind = (atLeast ? version >= asked : version == asked) ? RegExpProgram.COND_TRUE : RegExpProgram.COND_FALSE;
		}
		else
		{
			// A bare name, which must be a group's
			kind = RegExpProgram.COND_GROUP;
			reference = __reference(-1, __parseName(")".code));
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
		if (define && alternatives.length > 1) __error();
		if (condition != null) return CondLook(condition, yes, no);
		return Cond(kind, reference, yes, no);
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
		while (token != CLASS_END)
		{
			if (token == CLASS_SET || token == CLASS_HYPHEN)
			{
				// A hyphen after a set such as \d, or with nothing before it, is a literal
				if (token == CLASS_HYPHEN) set.addChar("-".code);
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
		}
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
				if (reference.groups.length == 0) __error();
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
		The code point every match starts with, as PCRE2's "first code unit",
		folded when caseless (then `firstCaseless` is set), or -1. Flash
		Player's engine starts a match only where the subject has it, which
		shows when a verb such as (*COMMIT) is in the pattern.
	**/
	@:noCompletion private function __firstChar(node:RegExpNode):Int
	{
		switch (node)
		{
			case Char(c, caseless):
				if (caseless)
				{
					__program.firstCaseless = true;
					return RegExpUnicode.fold(c);
				}
				return c;
			case Seq(items):
				for (item in items)
				{
					switch (item)
					{
						case Verb(_, _):
						default:
							return __firstChar(item);
					}
				}
				return -1;
			case Alt(items, _):
				var first = __firstChar(items[0]);
				var caseless = __program.firstCaseless;
				for (item in items)
				{
					__program.firstCaseless = false;
					if (__firstChar(item) != first || __program.firstCaseless != caseless) first = -1;
				}
				__program.firstCaseless = caseless;
				return first;
			case Group(_, body):
				return __firstChar(body);
			case Look(kind, body) if (kind == RegExpProgram.LOOK_ATOMIC):
				return __firstChar(body);
			case Repeat(body, min, _, _) if (min > 0):
				return __firstChar(body);
			default:
				return -1;
		}
	}

	@:noCompletion private static function __isAnchored(node:RegExpNode):Bool
	{
		return switch (node)
		{
			case Assert(kind): kind == RegExpProgram.ASSERT_SUBJECT_START;
			case Seq(items): items.length > 0 && __isAnchored(items[0]);
			case Alt(items, _):
				var all = true;
				for (item in items)
				{
					if (!__isAnchored(item)) all = false;
				}
				all;
			case Group(_, body): __isAnchored(body);
			case Look(kind, body): kind == RegExpProgram.LOOK_ATOMIC && __isAnchored(body);
			default: false;
		}
	}

	/**
		The fixed length of what a node matches, in code points, or -1 when
		it may vary or PCRE2 does not take it inside a lookbehind.
	**/
	@:noCompletion private static function __fixedLength(node:RegExpNode):Int
	{
		return switch (node)
		{
			case Empty, Assert(_), Look(_, _), Behind(_, _), Keep, Verb(_, _), Accept(_), Fail: 0;
			case Char(_, _), Set(_), Any(_): 1;
			case Seq(items):
				var total = 0;
				for (item in items)
				{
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
				}
				length;
			case Group(_, body): __fixedLength(body);
			case Repeat(body, min, max, _):
				var length = __fixedLength(body);
				(length < 0 || min != max) ? -1 : length * min;
			default: -1;
		}
	}

	@:noCompletion private static function __canBeEmpty(node:RegExpNode):Bool
	{
		return switch (node)
		{
			case Char(_, _), Set(_), Any(_), Newline, Grapheme, Fail: false;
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
				if (caseless)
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
			case Seq(items):
				for (item in items)
				{
					__emit(item);
				}
			case Alt(items, id):
				// An alternation that a (*THEN) goes to marks where it starts and tags its choices
				var then = id >= 0 && __thenTargets.indexOf(id) >= 0;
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
				if (__program.groupStarts[group] < 0) __program.groupStarts[group] = code.length;
				code.push(RegExpProgram.OP_OPEN);
				code.push(group);
				__emit(body);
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
			case Behind(negate, body):
				__emitBehind(negate, body);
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
			case Cond(kind, reference, yes, no):
				var at = code.length;
				code.push(RegExpProgram.OP_COND);
				code.push(kind);
				code.push(reference == null ? 0 : reference.groups[0]);
				code.push(0);
				__emit(yes);
				var jump = code.length;
				code.push(RegExpProgram.OP_JUMP);
				code.push(0);
				code[at + 3] = code.length;
				__emit(no);
				code[jump + 1] = code.length;
			case CondLook(condition, yes, no):
				var at = code.length;
				// The assertion's "otherwise" operand sends a failed condition to the second branch
				var otherwise = switch (condition)
				{
					case Behind(negate, body):
						__emitBehind(negate, body);
						at + 4;
					default:
						__emit(condition);
						at + 3;
				}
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
			case Accept(groups):
				code.push(RegExpProgram.OP_ACCEPT);
				code.push(groups.length);
				for (group in groups)
				{
					code.push(group);
				}
			case Fail:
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
		more than one alternative, or -1 when there is none and it acts as
		(*PRUNE).
	**/
	@:noCompletion private function __thenTarget(id:Int):Int
	{
		while (id >= 0 && !__alternationMulti[id])
		{
			id = __alternationParents[id];
		}
		return id;
	}

	@:noCompletion private function __emitBehind(negate:Bool, body:RegExpNode):Void
	{
		var code = __program.code;
		var alternatives = switch (body)
		{
			case Alt(items, _): items;
			default: [body];
		}
		var at = code.length;
		code.push(RegExpProgram.OP_LOOKBEHIND);
		code.push(negate ? 1 : 0);
		code.push(alternatives.length);
		code.push(0);
		code.push(-1);
		for (alternative in alternatives)
		{
			code.push(__fixedLength(alternative));
			code.push(0);
		}
		for (i in 0...alternatives.length)
		{
			code[at + 6 + 2 * i] = code.length;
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
			case Char(_, _), Set(_), Any(_): true;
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

	public function new(number:Int, name:String)
	{
		this.number = number;
		this.name = name;
		groups = [];
	}
}

@:noCompletion private enum RegExpNode
{
	Empty;
	Char(c:Int, caseless:Bool);
	Set(index:Int);
	Any(dotall:Bool);
	Seq(items:Array<RegExpNode>);
	Alt(items:Array<RegExpNode>, id:Int);
	Group(group:Int, body:RegExpNode);
	Look(kind:Int, body:RegExpNode);
	Behind(negate:Bool, body:RegExpNode);
	Repeat(body:RegExpNode, min:Int, max:Int, kind:Int);
	BackRef(reference:RegExpReference, caseless:Bool);
	Assert(kind:Int);
	Recurse(reference:RegExpReference);
	Cond(kind:Int, reference:RegExpReference, yes:RegExpNode, no:RegExpNode);
	CondLook(condition:RegExpNode, yes:RegExpNode, no:RegExpNode);
	Verb(kind:Int, value:Int);
	Accept(groups:Array<Int>);
	Fail;
	Keep;
	Newline;
	Grapheme;
}
