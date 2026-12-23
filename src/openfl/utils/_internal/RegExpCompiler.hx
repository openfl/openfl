package openfl.utils._internal;

import haxe.Int32;
import haxe.ds.ArraySort;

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

	// A program holds less than two to this power, as PCRE2 refuses a pattern that compiles too large
	@:noCompletion private static inline var MAX_CODE_BITS:Int = 20;
	@:noCompletion private static inline var MAX_CODE_POINT:Int = 0x10FFFF;
	@:noCompletion private static inline var MAX_REPEAT:Int = 65535;
	// How deep groups may go into one another. AIR takes 512 to 1000, by the kind of group. More could end the native
	// stack and the program with it, as 170 can in a debug build of hxcpp.
	@:noCompletion private static inline var MAX_NESTING:Int = #if (cpp && debug) 100 #else 500 #end;
	@:noCompletion private static inline var MAX_LOOKBEHIND:Int = 65535;
	@:noCompletion private static inline var MAX_NAME:Int = 32;
	@:noCompletion private static inline var MAX_MARK:Int = 255;

	// What __firstUnit() gives for a node that says nothing about how a match starts, and for one with no single start
	@:noCompletion private static inline var FIRST_OPEN:Int = -2;
	@:noCompletion private static inline var FIRST_NONE:Int = -1;

	@:noCompletion private var __text:RegExpSubject;
	@:noCompletion private var __source:Array<Int>;
	@:noCompletion private var __pos:Int;
	@:noCompletion private var __options:Int;
	@:noCompletion private var __inQuote:Bool;
	@:noCompletion private var __groupCount:Int;
	@:noCompletion private var __names:Array<String>;
	@:noCompletion private var __nameGroups:Array<Int>;
	@:noCompletion private var __refs:Array<RegExpReference>;
	@:noCompletion private var __openGroups:Array<Int>;
	@:noCompletion private var __groupNodes:Array<RegExpNode>;
	@:noCompletion private var __emitting:Array<Int>;
	@:noCompletion private var __emitCount:Int;
	@:noCompletion private var __nesting:Int;
	// The fixed lengths of the groups that one lookbehind calls
	@:noCompletion private var __groupLengths:Map<Int, Int>;
	@:noCompletion private var __program:RegExpProgram;
	@:noCompletion private var __atomicGroups:Array<Int>;
	@:noCompletion private var __hasThen:Bool;
	@:noCompletion private var __assertDepth:Int;

	@:noCompletion private function new(source:String, options:Int)
	{
		__text = new RegExpSubject(source);
		__source = __text.chars;
		__pos = 0;
		__options = options;
		__inQuote = false;
		__groupCount = 0;
		__names = [];
		__nameGroups = [];
		__refs = [];
		__openGroups = [];
		__groupNodes = [];
		__emitting = [0];
		__emitCount = 0;
		// The whole pattern is no group
		__nesting = -1;
		__atomicGroups = [];
		__hasThen = false;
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
		if (__peek() != -1) __error();
		__resolve();
		program.anchored = __isAnchored(node);
		// PCRE2 gives an anchored pattern no first code unit
		var first = program.anchored ? FIRST_NONE : __firstUnit(node);
		program.firstUnit = first < 0 ? -1 : first & 0xFF;
		program.firstCaseless = first & 0x100 != 0;
		program.groupCount = __groupCount;
		// Group 0 is the whole pattern; __emitGroup() fills in the others
		program.groupStarts = [0].concat([for (i in 0...__groupCount) -1]);
		__emitBody(node, 0);
		program.code.push(RegExpProgram.OP_MATCH);
		// The name table is in name order, and in group order for one name, as PCRE2's
		var order = [for (i in 0...__names.length) i];
		var names = __names;
		var groups = __nameGroups;
		ArraySort.sort(order, function(a, b) return Reflect.compare(names[a], names[b]));
		for (i in order)
		{
			program.names.push(names[i]);
			program.nameGroups.push(groups[i]);
		}
		return program;
	}

	// Parsing

	/**
		The code point at the position, or `offset` after it, -1 at the end.
		To look past the next one, look at each before it first.
	**/
	@:noCompletion private inline function __peek(offset:Int = 0):Int
	{
		return __source[__pos + offset];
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
						if (item == "LIMIT_MATCH=") program.matchLimit = Std.int(Math.min(value, RegExpProgram.MATCH_LIMIT));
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
			// 10.0, not 10: Neko would multiply two whole numbers as 32-bit integers
			value = value * 10.0 + __peek() - "0".code;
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
		if (!__isDigit(__peek())) return -1;
		var value = 0;
		while (__isDigit(__peek()))
		{
			if (value > 214748363) __error();
			value = value * 10 + __peek() - "0".code;
			__pos++;
		}
		return value;
	}

	/**
		The text up to the next `closing`, where the position is left, or an
		error when there is none.
	**/
	@:noCompletion private function __readUntil(closing:Int):String
	{
		var start = __pos;
		while (__peek() != closing)
		{
			if (__peek() < 0) __error();
			__pos++;
		}
		return __text.substring(start, __pos);
	}

	/**
		Reads up to `digits` octal digits, which go on from `value`.
	**/
	@:noCompletion private function __readOctal(value:Int, digits:Int):Int
	{
		while (digits != 0 && __peek() >= "0".code && __peek() <= "7".code)
		{
			value = value * 8 + __peek() - "0".code;
			if (value > MAX_CODE_POINT) __error();
			__pos++;
			digits--;
		}
		return value;
	}

	/**
		Skips what is not an item: white space and `#` comments with the x
		flag, `(?#...)` comments, and `\E` or an empty `\Q\E`.
	**/
	@:noCompletion private function __skipNoise():Void
	{
		while (true)
		{
			if (__options & EXTENDED != 0 && !__inQuote) __skipSpace();
			var c = __peek();
			if (c == "\\".code && __peek(1) == "E".code)
			{
				__inQuote = false;
				__pos += 2;
			}
			else if (__inQuote)
			{
				return;
			}
			else if (c == "(".code && __peek(1) == "?".code && __peek(2) == "#".code)
			{
				__readUntil(")".code);
				__pos++;
			}
			else if (c == "\\".code && __peek(1) == "Q".code)
			{
				__pos += 2;
				__inQuote = true;
			}
			else
			{
				return;
			}
		}
	}

	/**
		Skips the white space and the `#` comments of the x flag.
	**/
	@:noCompletion private function __skipSpace():Void
	{
		while (true)
		{
			var c = __peek();
			if (c == 0x20 || (c >= 0x09 && c <= 0x0D))
			{
				__pos++;
			}
			else if (c == "#".code)
			{
				// A comment runs to a newline, which goes with it; the LF of a CR LF then goes as white space
				var ended = false;
				while (!ended && __peek() >= 0)
				{
					ended = RegExpProgram.newlineLength(__program.newline, __source, __pos) > 0;
					__pos++;
				}
			}
			else
			{
				return;
			}
		}
	}

	@:noCompletion private function __parseAlternation(branchReset:Bool):RegExpNode
	{
		if (++__nesting > MAX_NESTING) __error();
		var alternatives = [];
		var groupBase = __groupCount;
		var groupMax = __groupCount;
		while (true)
		{
			alternatives.push(__parseSequence());
			groupMax = Std.int(Math.max(groupMax, __groupCount));
			if (__peek() != "|".code) break;
			__pos++;
			if (branchReset) __groupCount = groupBase;
		}
		__groupCount = groupMax;
		__nesting--;
		return Alt(alternatives);
	}

	@:noCompletion private function __parseSequence():RegExpNode
	{
		var items = [];
		while (true)
		{
			__skipNoise();
			var c = __peek();
			if (c < 0 || (!__inQuote && (c == "|".code || c == ")".code))) break;
			var atom = __parseAtom();
			// An option setting or a callout is no item, and a quantifier after it repeats nothing
			if (atom != null) items.push(__parseQuantifier(atom));
		}
		return Seq(items);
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
		var max = RegExpProgram.UNLIMITED;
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
			if (max < 0) max = RegExpProgram.UNLIMITED;
			if (max < min) __error();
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
		return switch (atom)
		{
			case Assert(RegExpProgram.ASSERT_WORD_START), Assert(RegExpProgram.ASSERT_WORD_END):
				// PCRE2 reads [[:<:]] as \b(?=\w) and [[:>:]] as \b(?<=\w), and the quantifier takes the lookaround
				min == 0 ? Assert(RegExpProgram.ASSERT_WORD_BOUNDARY) : atom;
			case Assert(_), Keep, Verb(_, _), Then, Accept(_, _), Fail:
				__error();
			case Look(RegExpProgram.LOOK_POSITIVE, _), Look(RegExpProgram.LOOK_NEGATIVE, _), Behind(_, _):
				// PCRE2 repeats an assertion at most once
				min > 0 ? atom : Repeat(atom, 0, max == 0 ? 0 : 1, kind);
			case Never:
				// PCRE2 leaves [] as it is whatever the quantifier, {0} included
				atom;
			case Char(_, _), Set(_), Any(_), Unit, Newline, Grapheme, BackRef(_, _) if (max == 0):
				Nothing;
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
				// A quantifier with nothing to repeat, after another one too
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
	@:noCompletion private function __escapeChar(c:Int):Int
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
			case "b".code:
				// In a class; outside one it is a word boundary
				return 0x08;
			case "0".code, "1".code, "2".code, "3".code, "4".code, "5".code, "6".code, "7".code:
				// An octal number of up to three digits
				return __readOctal(c - "0".code, 2);
			case "o".code:
				if (__peek() != "{".code || __peek(1) == "}".code) __error();
				__pos++;
				var value = __readOctal(0, -1);
				if (__peek() != "}".code) __error();
				__pos++;
				return __noSurrogate(value);
			case "x".code:
				// PCRE2_ALT_BSUX: \x takes exactly two hex digits, otherwise it is the letter x
				var value = __hexDigits(2);
				return value < 0 ? "x".code : value;
			case "u".code:
				// PCRE2_ALT_BSUX: \u takes exactly four hex digits, otherwise it is the letter u
				var value = __hexDigits(4);
				return value < 0 ? "u".code : __noSurrogate(value);
			case "U".code:
				return "U".code;
			case "c".code:
				var next = __peek();
				if (next < 0x20 || next > 0x7E) __error();
				__pos++;
				if (next >= "a".code && next <= "z".code) next -= 32;
				return next ^ 0x40;
			default:
				// Perl's case escapes are errors; any other letter PCRE2 10.22 does not know is itself
				if (c == "l".code || c == "L".code) return -1;
				return c;
		}
	}

	@:noCompletion private static function __noSurrogate(value:Int):Int
	{
		if (value >= 0xD800 && value <= 0xDFFF) __error();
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
		var name:String;
		if (__peek() == "{".code)
		{
			__pos++;
			if (__peek() == "^".code)
			{
				negate = !negate;
				__pos++;
			}
			name = __readUntil("}".code);
		}
		else
		{
			name = __text.substring(__pos, __pos + 1);
		}
		__pos++;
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
		var c = __peek();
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
		var value = __escapeChar(c);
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
			if (sign == "+".code || sign == "-".code || __isDigit(sign))
			{
				if (!__isDigit(sign)) __pos++;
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
		if (sign == "-".code || __isDigit(sign))
		{
			if (sign == "-".code) __pos++;
			var number = __readNumber();
			if (number <= 0) __error();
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
		var start = __pos;
		if (__isDigit(__peek())) __error();
		while (true)
		{
			var c = __peek();
			if (!((c >= "a".code && c <= "z".code) || (c >= "A".code && c <= "Z".code) || __isDigit(c) || c == "_".code)) break;
			__pos++;
		}
		var name = __text.substring(start, __pos);
		if (name == "" || name.length > MAX_NAME || __peek() != close) __error();
		__pos++;
		return name;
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
				return Seq([__parseBody(false)]);
			case "|".code:
				__pos++;
				return Seq([__parseBody(true)]);
			case ">".code:
				__pos++;
				return Look(RegExpProgram.LOOK_ATOMIC, __parseBody(false));
			case "=".code:
				__pos++;
				return Look(RegExpProgram.LOOK_POSITIVE, __parseAssertion());
			case "!".code:
				__pos++;
				return Look(RegExpProgram.LOOK_NEGATIVE, __parseAssertion());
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
				__close();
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
				if (c == "+".code || __isDigit(c) || (c == "-".code && __isDigit(__peek(1))))
				{
					if (!__isDigit(c)) __pos++;
					var number = __readNumber();
					if (number < 0) __error();
					__close();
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
		if (__isDigit(c))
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
			while (true)
			{
				__pos++;
				if (__peek() < 0) __error();
				if (__peek() != close) continue;
				// The closing character twice stands for itself
				__pos++;
				if (__peek() != close) break;
			}
		}
		__close();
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
		var node = __parseBody(false);
		__options = saved;
		return Seq([node]);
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
			case Alt(items): Behind(negate, items);
			default: null;
		}
	}

	@:noCompletion private function __parseVerb():RegExpNode
	{
		__pos++;
		var start = __pos;
		var verb = __readUntil(")".code);
		var name:String = null;
		var colon = verb.indexOf(":");
		if (colon >= 0)
		{
			// The verbs are ASCII, so that the name starts at the same code point
			if (__text.utf8Offset(__pos) - __text.utf8Offset(start + colon + 1) > MAX_MARK) __error();
			// An empty name is no name
			if (colon < verb.length - 1) name = verb.substr(colon + 1);
			verb = verb.substr(0, colon);
		}
		__pos++;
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
				__hasThen = true;
				return Then;
			case "MARK", "" if (name != null):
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
			var kind = __peek(1) == "=".code ? RegExpProgram.LOOK_POSITIVE : RegExpProgram.LOOK_NEGATIVE;
			__pos += 2;
			condition = Look(kind, __parseAssertion());
		}
		else if (c == "?".code && __peek(1) == "<".code && (__peek(2) == "=".code || __peek(2) == "!".code))
		{
			var negate = __peek(2) == "!".code;
			__pos += 3;
			condition = __parseBehind(negate);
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
		var body = __parseAlternation(false);
		__close();
		__options = saved;
		var alternatives = switch (body)
		{
			case Alt(items): items;
			default: null;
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
		if (!__isDigit(__peek())) __error();
		var major = __readVersionNumber();
		var minor:Int32 = 0;
		if (__peek() == ".".code)
		{
			__pos++;
			minor = __readVersionNumber();
			// 10.2 is 10.20, and so is 10.02
			if (minor < 10) minor *= 10;
			if (minor > 99) __error();
		}
		__close();
		return atLeast ? major < 10 || (major == 10 && minor <= 22) : major == 10 && minor == 22;
	}

	/**
		Reads the digits of a version number, which PCRE2 does not check for
		32 bits: 4294967306 is 10. With no digit it is 0.
	**/
	@:noCompletion private function __readVersionNumber():Int32
	{
		var value:Int32 = 0;
		while (__isDigit(__peek()))
		{
			value = value * 10 + (__peek() - "0".code);
			__pos++;
		}
		return value;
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
					if (__classChar < low) __error();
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
			var c = __peek();
			if (c < 0) __error();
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
			var e = __peek();
			__pos++;
			if (set != null && __escapeSet(e, set)) return CLASS_SET;
			switch (e)
			{
				case "d".code, "D".code, "w".code, "W".code, "s".code, "S".code, "h".code, "H".code, "v".code, "V".code, "p".code, "P".code, "N".code, "R".code, "X".code, "B".code, "A".code, "Z".code, "z".code, "G".code, "K".code, "k".code, "C".code:
					return __error();
				default:
			}
			var value = __escapeChar(e);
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
		while (true)
		{
			var c = __peek(i);
			// PCRE2 looks for the end of the POSIX syntax up to a NUL
			if (c <= 0) return false;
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
		var name = __readUntil(":".code);
		__pos += 2;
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
			case "ascii":
				if (negate)
				{
					set.addRange(128, MAX_CODE_POINT);
				}
				else
				{
					set.addRange(0, 127);
				}
			case "xdigit":
				if (negate)
				{
					set.addRange(0, "0".code - 1);
					set.addRange("9".code + 1, "A".code - 1);
					set.addRange("F".code + 1, "a".code - 1);
					set.addRange("f".code + 1, MAX_CODE_POINT);
				}
				else
				{
					set.addRange("0".code, "9".code);
					set.addRange("A".code, "F".code);
					set.addRange("a".code, "f".code);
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
					if (reference.openGroups.indexOf(group) >= 0) __atomicGroups.push(group);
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
			case Alt(items):
				var first = __firstUnit(items[0]);
				for (i in 1...items.length)
				{
					if (__firstUnit(items[i]) != first) first = FIRST_NONE;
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
			case Empty, Look(_, _), Behind(_, _), Keep, Verb(_, _), Then, Fail:
				FIRST_OPEN;
			default:
				FIRST_NONE;
		}
	}

	@:noCompletion private static function __firstUnitOf(yes:RegExpNode, no:RegExpNode):Int
	{
		return no.match(Empty) ? FIRST_NONE : __firstUnit(Alt([yes, no]));
	}

	/**
		Whether every match is tried at the start offset alone, as PCRE2 tells
		it from what each alternative starts with. It shows when a
		`(*SKIP:name)` would have a start tried again, and where a conditional
		group with one branch is taken for that branch.
	**/
	@:noCompletion private static function __isAnchored(node:RegExpNode):Bool
	{
		return switch (node)
		{
			case Assert(kind): kind == RegExpProgram.ASSERT_SUBJECT_START || kind == RegExpProgram.ASSERT_START_OFFSET;
			case Seq(items):
				var first = Lambda.find(items, function(item) return !item.match(Nothing));
				first != null && __isAnchored(first);
			case Alt(items): Lambda.foreach(items, __isAnchored);
			case Group(_, body): __isAnchored(body);
			case Look(kind, body): kind != RegExpProgram.LOOK_NEGATIVE && __isAnchored(body);
			case Repeat(body, min, _, _): min > 0 && __isAnchored(body);
			case Cond(_, first, no), CondLook(first, _, no): __isAnchored(first) && (no.match(Empty) || __isAnchored(no));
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
					if (total > MAX_LOOKBEHIND) return -1;
				}
				total;
			case Alt(items):
				var length = __fixedLength(items[0]);
				for (i in 1...items.length)
				{
					// ...and looks at no alternative after the one with the (*ACCEPT)
					if (__hasAccept(items[i - 1])) break;
					if (__fixedLength(items[i]) != length) return -1;
				}
				length;
			case Group(_, body), Look(RegExpProgram.LOOK_ATOMIC, body): __fixedLength(body);
			case Empty, Nothing, Assert(_), Look(_, _), Behind(_, _), Keep, Verb(_, _), Then, Accept(_, _), Fail, Never: 0;
			case Repeat(body, min, max, _):
				var length = __fixedLength(body);
				(length < 0 || min != max || length * min > MAX_LOOKBEHIND) ? -1 : length * min;
			case Cond(_, yes, no), CondLook(_, yes, no): __fixedLength(no.match(Empty) ? yes : Alt([yes, no]));
			case Recurse(reference):
				// A call of a group from inside itself has no fixed length
				var group = reference.groups[0];
				if (__emitting.indexOf(group) >= 0) return -1;
				// Groups that call one another would be measured again for each way to them
				if (!__groupLengths.exists(group))
				{
					__emitting.push(group);
					__groupLengths.set(group, __fixedLength(__groupNodes[group]));
					__emitting.pop();
				}
				__groupLengths.get(group);
			default: -1;
		}
	}

	@:noCompletion private static function __hasAccept(node:RegExpNode):Bool
	{
		return switch (node)
		{
			case Seq(items) if (Lambda.exists(items, function(item) return item.match(Accept(_, _)))): true;
			default: false;
		}
	}

	@:noCompletion private static function __canBeEmpty(node:RegExpNode):Bool
	{
		return switch (node)
		{
			case Char(_, _), Set(_), Any(_), Unit, Newline, Grapheme, Fail, Never: false;
			case Seq(items): Lambda.foreach(items, __canBeEmpty);
			case Alt(items): Lambda.exists(items, __canBeEmpty);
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
		// Copies of a group that has no code count as well
		if ((code.length | ++__emitCount) >> MAX_CODE_BITS != 0) __error();
		switch (node)
		{
			case Empty, Nothing:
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
			case Alt(_):
				__emitBody(node, -1);
			case Group(group, body):
				// A group that holds a back-reference to itself is atomic, as in PCRE2
				if (__atomicGroups.indexOf(group) >= 0)
				{
					__emitLook(RegExpProgram.LOOK_ATOMIC, function() __emitGroup(group, body));
				}
				else
				{
					__emitGroup(group, body);
				}
			case Look(kind, body):
				__emitLook(kind, function() __emit(body));
			case Behind(negate, alternatives):
				__emitBehind(negate, alternatives);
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
				// The assertion's "otherwise" operand sends a failed condition to the second branch
				var otherwise = code.length + 3;
				__emit(condition);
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
				code.push(value);
			case Then:
				// It holds where it is, by which PCRE2 tells the alternation it goes to
				code.push(RegExpProgram.OP_VERB);
				code.push(RegExpProgram.VERB_THEN);
				code.push(code.length);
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
		Emits the alternation `body`, which is the whole of `group`, or of no
		group with -1. With a (*THEN) in the pattern each alternative says
		where it ends, and whose it is.
	**/
	@:noCompletion private function __emitBody(body:RegExpNode, group:Int):Void
	{
		var code = __program.code;
		var items = switch (body)
		{
			case Alt(items): items;
			default: null;
		}
		var then = __hasThen && items.length > 1;
		var jumps = [];
		for (i in 0...items.length - 1)
		{
			var split = code.length;
			code.push(then ? RegExpProgram.OP_SPLIT_ALT : RegExpProgram.OP_SPLIT);
			code.push(split + (then ? 4 : 3));
			code.push(0);
			if (then) code.push(group);
			__emit(items[i]);
			jumps.push(code.length);
			code.push(RegExpProgram.OP_JUMP);
			code.push(0);
			code[split + 2] = code.length;
		}
		var last = code.length;
		if (then)
		{
			code.push(RegExpProgram.OP_ALT_LAST);
			code.push(0);
			code.push(group);
		}
		__emit(items[items.length - 1]);
		if (then) code[last + 1] = code.length;
		for (jump in jumps)
		{
			code[jump + 1] = code.length;
		}
	}

	@:noCompletion private function __emitGroup(group:Int, body:RegExpNode):Void
	{
		var code = __program.code;
		if (__program.groupStarts[group] == -1) __program.groupStarts[group] = code.length;
		code.push(RegExpProgram.OP_OPEN);
		code.push(group);
		__emitting.push(group);
		__emitBody(body, group);
		__emitting.pop();
		code.push(RegExpProgram.OP_CLOSE);
		code.push(group);
	}

	@:noCompletion private function __emitLook(kind:Int, emitBody:Void->Void):Void
	{
		var code = __program.code;
		var at = code.length;
		code.push(RegExpProgram.OP_LOOK);
		code.push(kind);
		code.push(0);
		code.push(-1);
		emitBody();
		code.push(RegExpProgram.OP_MATCH);
		code[at + 2] = code.length;
	}

	@:noCompletion private function __emitBehind(negate:Bool, alternatives:Array<RegExpNode>):Void
	{
		var code = __program.code;
		var at = code.length;
		code.push(RegExpProgram.OP_LOOKBEHIND);
		code.push(negate ? RegExpProgram.LOOK_NEGATIVE : RegExpProgram.LOOK_POSITIVE);
		code.push(0);
		code.push(-1);
		code.push(alternatives.length);
		__groupLengths = new Map();
		for (alternative in alternatives)
		{
			var length = __fixedLength(alternative);
			if (length < 0) __error();
			code.push(length);
			code.push(0);
		}
		for (i in 0...alternatives.length)
		{
			code[at + 6 + 2 * i] = code.length;
			__emit(alternatives[i]);
			code.push(RegExpProgram.OP_MATCH);
		}
		code[at + 2] = code.length;
	}

	@:noCompletion private function __emitRepeat(body:RegExpNode, min:Int, max:Int, kind:Int):Void
	{
		switch (body)
		{
			case Char(_, _), Set(_), Any(_), Unit:
				var code = __program.code;
				code.push(RegExpProgram.OP_REPEAT);
				code.push(kind);
				code.push(min);
				code.push(max);
				__emit(body);
			// (?:a)+ is as fast as a+
			case Seq([Alt([Seq([item = (Char(_, _) | Set(_) | Any(_) | Unit)])])]):
				__emitRepeat(item, min, max, kind);
			default:
				if (kind == RegExpProgram.REPEAT_POSSESSIVE)
				{
					__emitPossessive(body, min, max);
				}
				else
				{
					__emitLoop(body, min, max, kind == RegExpProgram.REPEAT_LAZY);
				}
		}
	}

	@:noCompletion private function __emitPossessive(body:RegExpNode, min:Int, max:Int):Void
	{
		if (max == RegExpProgram.UNLIMITED && min < 2)
		{
			__emitLook(RegExpProgram.LOOK_POSSESSIVE, function() __emitLoop(body, min, max, false));
		}
		else if (max == RegExpProgram.UNLIMITED)
		{
			// Only the last copy is PCRE2's possessive loop, and the copies before it make an atomic group with it
			__emitLook(RegExpProgram.LOOK_ATOMIC, function()
			{
				__emitLoop(body, min - 1, min - 1, false);
				__emitPossessive(body, 1, max);
			});
		}
		else
		{
			__emitLook(RegExpProgram.LOOK_ATOMIC, function() __emitLoop(body, min, max, false));
		}
	}

	@:noCompletion private function __emitLoop(body:RegExpNode, min:Int, max:Int, lazy:Bool):Void
	{
		var code = __program.code;
		if (max == RegExpProgram.UNLIMITED)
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
			var register = __program.registerCount;
			if (empty)
			{
				__program.registerCount++;
				code.push(RegExpProgram.OP_MARK);
				code.push(register);
			}
			__emit(body);
			var check = code.length;
			if (empty)
			{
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
			if (empty) code[check + 2] = exit;
		}
		else if (max == 0)
		{
			// Jumped over, but there for a call of a group in it
			var jump = code.length;
			code.push(RegExpProgram.OP_JUMP);
			code.push(0);
			__emit(body);
			code[jump + 1] = code.length;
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

	/** What `a{0}` leaves: PCRE2 drops it, but for the first code unit it still counts. **/
	Nothing;
	Char(c:Int, caseless:Bool);
	Set(index:Int);
	Any(dotall:Bool);
	Unit;
	Seq(items:Array<RegExpNode>);
	Alt(items:Array<RegExpNode>);
	Group(group:Int, body:RegExpNode);
	Look(kind:Int, body:RegExpNode);
	Behind(negate:Bool, alternatives:Array<RegExpNode>);
	Repeat(body:RegExpNode, min:Int, max:Int, kind:Int);
	BackRef(reference:RegExpReference, caseless:Bool);
	Assert(kind:Int);
	Recurse(reference:RegExpReference);
	Cond(reference:RegExpReference, yes:RegExpNode, no:RegExpNode);
	CondLook(condition:RegExpNode, yes:RegExpNode, no:RegExpNode);
	Verb(kind:Int, value:Int);
	Then;
	Accept(groups:Array<Int>, inAssertion:Bool);
	Fail;
	Never;
	Keep;
	Newline;
	Grapheme;
}
