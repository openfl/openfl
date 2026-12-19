package openfl.utils._internal;

/**
	A compiled regular expression and the backtracking machine that runs it.

	The program is an array of instructions, each an opcode and its operands.
	The machine keeps one stack of four-integer frames: choices to come back
	to, and the old values of registers (captures and loop marks) to restore
	when it backtracks past where they were set. Atomic groups, lookarounds
	and subroutine calls run as nested runs on the same stack, so the native
	stack grows only with the nesting of the pattern, never with the length
	of the subject.
**/
@:noCompletion class RegExpProgram
{
	public static inline var OP_MATCH:Int = 0;
	public static inline var OP_CHAR:Int = 1;
	public static inline var OP_CHARI:Int = 2;
	public static inline var OP_ANY:Int = 3;
	public static inline var OP_ALL:Int = 4;
	public static inline var OP_SET:Int = 5;
	public static inline var OP_SPLIT:Int = 6;
	public static inline var OP_JUMP:Int = 7;
	public static inline var OP_OPEN:Int = 8;
	public static inline var OP_CLOSE:Int = 9;
	public static inline var OP_MARK:Int = 10;
	public static inline var OP_IF_EMPTY:Int = 11;
	public static inline var OP_ASSERT:Int = 12;
	public static inline var OP_BACKREF:Int = 13;
	public static inline var OP_REPEAT:Int = 14;
	public static inline var OP_LOOK:Int = 15;
	public static inline var OP_LOOKBEHIND:Int = 16;
	public static inline var OP_RECURSE:Int = 17;
	public static inline var OP_COND:Int = 18;
	public static inline var OP_FAIL:Int = 19;
	public static inline var OP_ACCEPT:Int = 20;
	public static inline var OP_KEEP:Int = 21;
	public static inline var OP_NEWLINE:Int = 22;
	public static inline var OP_GRAPHEME:Int = 23;
	public static inline var OP_VERB:Int = 24;
	public static inline var OP_ALT_START:Int = 25;
	public static inline var OP_SPLIT_ALT:Int = 26;

	public static inline var LOOK_AHEAD:Int = 0;
	public static inline var LOOK_NOT_AHEAD:Int = 1;
	public static inline var LOOK_ATOMIC:Int = 2;

	public static inline var ASSERT_SUBJECT_START:Int = 0;
	public static inline var ASSERT_LINE_START:Int = 1;
	public static inline var ASSERT_SUBJECT_END:Int = 2;
	public static inline var ASSERT_END_OR_FINAL_NEWLINE:Int = 3;
	public static inline var ASSERT_LINE_END:Int = 4;
	public static inline var ASSERT_START_OFFSET:Int = 5;
	public static inline var ASSERT_WORD_BOUNDARY:Int = 6;
	public static inline var ASSERT_NOT_WORD_BOUNDARY:Int = 7;
	public static inline var ASSERT_WORD_START:Int = 8;
	public static inline var ASSERT_WORD_END:Int = 9;

	public static inline var REPEAT_GREEDY:Int = 0;
	public static inline var REPEAT_LAZY:Int = 1;
	public static inline var REPEAT_POSSESSIVE:Int = 2;

	public static inline var COND_GROUP:Int = 0;
	public static inline var COND_RECURSION:Int = 1;
	public static inline var COND_RECURSION_GROUP:Int = 2;
	public static inline var COND_FALSE:Int = 3;
	public static inline var COND_TRUE:Int = 4;

	public static inline var VERB_COMMIT:Int = 0;
	public static inline var VERB_PRUNE:Int = 1;
	public static inline var VERB_SKIP:Int = 2;
	public static inline var VERB_SKIP_NAME:Int = 3;
	public static inline var VERB_THEN:Int = 4;
	public static inline var VERB_MARK:Int = 5;

	public static inline var NEWLINE_ANY:Int = 0;
	public static inline var NEWLINE_CR:Int = 1;
	public static inline var NEWLINE_LF:Int = 2;
	public static inline var NEWLINE_CRLF:Int = 3;
	public static inline var NEWLINE_ANYCRLF:Int = 4;

	// What a run gives back when it does not end at a position
	@:noCompletion private static inline var RESULT_FAIL:Int = -1;
	@:noCompletion private static inline var RESULT_ABORT:Int = -2;
	@:noCompletion private static inline var RESULT_PRUNE:Int = -3;
	@:noCompletion private static inline var RESULT_SKIP:Int = -4;

	@:noCompletion private static inline var MODE_TOP:Int = 0;
	@:noCompletion private static inline var MODE_SUB:Int = 1;
	@:noCompletion private static inline var MODE_CALL:Int = 2;

	@:noCompletion private static inline var FRAME_UNDO:Int = 0;
	@:noCompletion private static inline var FRAME_CHOICE:Int = 1;
	@:noCompletion private static inline var FRAME_GREEDY:Int = 2;
	@:noCompletion private static inline var FRAME_LAZY:Int = 3;
	@:noCompletion private static inline var FRAME_VERB:Int = 4;
	@:noCompletion private static inline var FRAME_ALT:Int = 5;
	@:noCompletion private static inline var FRAME_ALT_START:Int = 6;

	/**
		PCRE2's default match limit: past this many steps back, the match
		fails, as Flash Player's does.
	**/
	public static inline var MATCH_LIMIT:Int = 10000000;

	public var code:Array<Int>;
	public var sets:Array<RegExpCharSet>;
	public var groupCount:Int;
	public var registerCount:Int;
	public var groupStarts:Array<Int>;
	public var names:Array<String>;
	public var nameGroups:Array<Int>;
	public var newline:Int;
	public var bsrUnicode:Bool;
	public var hasCROrLF:Bool;
	public var notEmpty:Bool;
	public var notEmptyAtStart:Bool;
	public var anchored:Bool;
	public var firstChar:Int;
	public var firstCaseless:Bool;
	public var noStartOptimize:Bool;
	public var matchLimit:Int;
	public var markNames:Array<String>;

	/**
		After a successful `exec()`: the start and end of each group, group 0
		being the whole match, as code point indexes, -1 for a group that did
		not take part.
	**/
	public var captures:Array<Int>;

	@:noCompletion private var __subject:RegExpSubject;
	@:noCompletion private var __chars:Array<Int>;
	@:noCompletion private var __length:Int;
	@:noCompletion private var __regs:Array<Int>;
	@:noCompletion private var __stack:Array<Int>;
	@:noCompletion private var __top:Int;
	@:noCompletion private var __openBase:Int;
	@:noCompletion private var __markBase:Int;
	@:noCompletion private var __keep:Int;
	@:noCompletion private var __startOffset:Int;
	@:noCompletion private var __steps:Int;
	@:noCompletion private var __skipTo:Int;
	@:noCompletion private var __recursionGroups:Array<Int>;
	@:noCompletion private var __recursionPositions:Array<Int>;

	public function new()
	{
		code = [];
		sets = [];
		groupCount = 0;
		registerCount = 0;
		groupStarts = [];
		names = [];
		nameGroups = [];
		newline = NEWLINE_ANY;
		bsrUnicode = false;
		hasCROrLF = false;
		notEmpty = false;
		notEmptyAtStart = false;
		anchored = false;
		firstChar = -1;
		firstCaseless = false;
		noStartOptimize = false;
		matchLimit = MATCH_LIMIT;
		markNames = [];
	}

	/**
		Looks for a match that starts at code point `start` or later. On
		success, `captures` holds the groups.
	**/
	public function exec(subject:RegExpSubject, start:Int):Bool
	{
		captures = null;
		var length = subject.length;
		if (start < 0 || start > length) return false;
		__subject = subject;
		__chars = subject.chars;
		__length = length;
		__startOffset = start;
		__openBase = 2 * (groupCount + 1);
		__markBase = __openBase + groupCount + 1;
		__keep = __markBase + registerCount;
		var count = __keep + 1;
		if (__regs == null || __regs.length != count)
		{
			__regs = [for (i in 0...count) -1];
		}
		if (__stack == null) __stack = [];
		__recursionGroups = [];
		__recursionPositions = [];
		__steps = 0;
		var chars = __chars;
		var pos = start;
		var found = false;
		var first = noStartOptimize ? -1 : firstChar;
		while (pos <= length)
		{
			if (anchored && pos > 0) break;
			if (first >= 0)
			{
				// Start only where the first character is, as PCRE2 does
				while (pos < length && chars[pos] != first && (!firstCaseless || RegExpUnicode.fold(chars[pos]) != first))
				{
					pos++;
				}
				if (pos >= length) break;
			}
			for (i in 0...count)
			{
				__regs[i] = -1;
			}
			__regs[__keep] = pos;
			__top = 0;
			var end = __run(0, pos, MODE_TOP, -1);
			if (end >= 0)
			{
				var regs = __regs;
				var out = [for (i in 0...__openBase) regs[i]];
				out[0] = regs[__keep];
				out[1] = end;
				captures = out;
				found = true;
				break;
			}
			if (end == RESULT_ABORT) break;
			if (end == RESULT_SKIP && __skipTo > pos)
			{
				pos = __skipTo;
			}
			else
			{
				pos++;
				// A failed start at CR LF moves past both when the pattern matches neither, as PCRE2 does
				if (pos > start && pos < length && chars[pos - 1] == 0x0D && chars[pos] == 0x0A && !hasCROrLF
					&& (newline == NEWLINE_ANY || newline == NEWLINE_ANYCRLF || newline == NEWLINE_CRLF))
				{
					pos++;
				}
			}
		}
		__subject = null;
		__chars = null;
		return found;
	}

	@:noCompletion private inline function __push(tag:Int, a:Int, b:Int, c:Int):Void
	{
		var stack = __stack;
		var top = __top;
		stack[top] = tag;
		stack[top + 1] = a;
		stack[top + 2] = b;
		stack[top + 3] = c;
		__top = top + 4;
	}

	@:noCompletion private inline function __set(register:Int, value:Int):Void
	{
		var old = __regs[register];
		if (old != value)
		{
			__push(FRAME_UNDO, register, old, 0);
			__regs[register] = value;
		}
	}

	/**
		Undoes the register changes of the frames above `base` and drops them.
	**/
	@:noCompletion private function __unwind(base:Int):Void
	{
		var stack = __stack;
		var top = __top;
		while (top > base)
		{
			top -= 4;
			if (stack[top] == FRAME_UNDO) __regs[stack[top + 1]] = stack[top + 2];
		}
		__top = base;
	}

	/**
		Drops the frames above `base` that are choices, keeping those that
		restore registers, so that a later step back past this point still
		restores them.
	**/
	@:noCompletion private function __commit(base:Int):Void
	{
		var stack = __stack;
		var write = base;
		var read = base;
		var top = __top;
		while (read < top)
		{
			if (stack[read] == FRAME_UNDO)
			{
				if (write != read)
				{
					stack[write] = FRAME_UNDO;
					stack[write + 1] = stack[read + 1];
					stack[write + 2] = stack[read + 2];
					stack[write + 3] = 0;
				}
				write += 4;
			}
			read += 4;
		}
		__top = write;
	}

	@:noCompletion private inline function __isNewlineAt(pos:Int):Bool
	{
		return __newlineLength(pos) > 0;
	}

	/**
		The length of the newline that starts at `pos`, or 0.
	**/
	@:noCompletion private function __newlineLength(pos:Int):Int
	{
		if (pos >= __length) return 0;
		var c = __chars[pos];
		if (c > 0x0D && c != 0x85 && c != 0x2028 && c != 0x2029) return 0;
		var crlf = c == 0x0D && pos + 1 < __length && __chars[pos + 1] == 0x0A;
		return switch (newline)
		{
			case NEWLINE_CR: c == 0x0D ? 1 : 0;
			case NEWLINE_LF: c == 0x0A ? 1 : 0;
			case NEWLINE_CRLF: crlf ? 2 : 0;
			case NEWLINE_ANYCRLF: crlf ? 2 : (c == 0x0D || c == 0x0A) ? 1 : 0;
			default: crlf ? 2 : (c >= 0x0A && c <= 0x0D) || c == 0x85 || c == 0x2028 || c == 0x2029 ? 1 : 0;
		}
	}

	/**
		Whether a newline ends just before `pos`.
	**/
	@:noCompletion private function __wasNewline(pos:Int):Bool
	{
		if (pos <= 0) return false;
		var c = __chars[pos - 1];
		return switch (newline)
		{
			case NEWLINE_CR: c == 0x0D;
			case NEWLINE_LF: c == 0x0A;
			case NEWLINE_CRLF: c == 0x0A && pos >= 2 && __chars[pos - 2] == 0x0D;
			case NEWLINE_ANYCRLF: c == 0x0A || c == 0x0D;
			default: (c >= 0x0A && c <= 0x0D) || c == 0x85 || c == 0x2028 || c == 0x2029;
		}
	}

	@:noCompletion private function __isWordAt(pos:Int):Bool
	{
		return pos >= 0 && pos < __length && RegExpCharSet.isWord(__chars[pos]);
	}

	@:noCompletion private function __assert(kind:Int, pos:Int):Bool
	{
		return switch (kind)
		{
			case ASSERT_SUBJECT_START: pos == 0;
			case ASSERT_LINE_START: pos == 0 || (pos < __length && __wasNewline(pos));
			case ASSERT_SUBJECT_END: pos == __length;
			case ASSERT_END_OR_FINAL_NEWLINE:
				pos == __length || pos + __newlineLength(pos) == __length && __newlineLength(pos) > 0;
			case ASSERT_LINE_END: pos == __length || __isNewlineAt(pos);
			case ASSERT_START_OFFSET: pos == __startOffset;
			case ASSERT_WORD_BOUNDARY: __isWordAt(pos - 1) != __isWordAt(pos);
			case ASSERT_NOT_WORD_BOUNDARY: __isWordAt(pos - 1) == __isWordAt(pos);
			case ASSERT_WORD_START: !__isWordAt(pos - 1) && __isWordAt(pos);
			case ASSERT_WORD_END: __isWordAt(pos - 1) && !__isWordAt(pos);
			default: false;
		}
	}

	/**
		Whether the one-character instruction at `pc` matches code point `c`.
	**/
	@:noCompletion private function __matchItem(pc:Int, c:Int, pos:Int):Bool
	{
		return switch (code[pc])
		{
			case OP_CHAR: c == code[pc + 1];
			case OP_CHARI: c == code[pc + 1] || RegExpUnicode.fold(c) == code[pc + 1];
			case OP_ANY: !__isNewlineAt(pos);
			case OP_ALL: true;
			default: sets[code[pc + 1]].matches(c);
		}
	}

	/**
		The length of the back-reference to the first set group of `count`
		groups at `pc` that matches at `pos`: 0 when none of them is set, as
		PCRE2_MATCH_UNSET_BACKREF has it, -1 when the set one does not match.
	**/
	@:noCompletion private function __backref(pc:Int, pos:Int):Int
	{
		var caseless = code[pc + 1] == 1;
		var count = code[pc + 2];
		var group = -1;
		for (i in 0...count)
		{
			var g = code[pc + 3 + i];
			if (__regs[2 * g] >= 0)
			{
				group = g;
				break;
			}
		}
		if (group < 0) return 0;
		var start = __regs[2 * group];
		var end = __regs[2 * group + 1];
		var length = end - start;
		if (pos + length > __length) return -1;
		var chars = __chars;
		for (i in 0...length)
		{
			var a = chars[start + i];
			var b = chars[pos + i];
			if (a != b && (!caseless || RegExpUnicode.fold(a) != RegExpUnicode.fold(b))) return -1;
		}
		return length;
	}

	/**
		The length of an extended grapheme cluster at `pos`, by the rules of
		Unicode 8.0 (UAX #29) that PCRE2 10.22 follows: CR LF stay together,
		a control stands alone, Hangul jamo join into syllables, regional
		indicators join, and marks and joiners join what comes before them.
	**/
	@:noCompletion private function __graphemeLength(pos:Int):Int
	{
		if (pos >= __length) return -1;
		var chars = __chars;
		var previous = __graphemeBreak(chars[pos]);
		var length = 1;
		while (pos + length < __length)
		{
			var next = __graphemeBreak(chars[pos + length]);
			var join = switch (previous)
			{
				case GRAPHEME_CR: next == GRAPHEME_LF;
				case GRAPHEME_LF, GRAPHEME_CONTROL: false;
				default:
					switch (next)
					{
						case GRAPHEME_EXTEND: true;
						case GRAPHEME_CR, GRAPHEME_LF, GRAPHEME_CONTROL: false;
						case GRAPHEME_REGIONAL: previous == GRAPHEME_REGIONAL;
						case GRAPHEME_L: previous == GRAPHEME_L;
						case GRAPHEME_V: previous == GRAPHEME_L || previous == GRAPHEME_V || previous == GRAPHEME_LV;
						case GRAPHEME_LV, GRAPHEME_LVT: previous == GRAPHEME_L;
						case GRAPHEME_T: previous == GRAPHEME_V || previous == GRAPHEME_LV || previous == GRAPHEME_LVT || previous == GRAPHEME_T;
						default: false;
					}
			}
			if (!join) break;
			previous = next;
			length++;
		}
		return length;
	}

	@:noCompletion private static inline var GRAPHEME_OTHER:Int = 0;
	@:noCompletion private static inline var GRAPHEME_CR:Int = 1;
	@:noCompletion private static inline var GRAPHEME_LF:Int = 2;
	@:noCompletion private static inline var GRAPHEME_CONTROL:Int = 3;
	@:noCompletion private static inline var GRAPHEME_EXTEND:Int = 4;
	@:noCompletion private static inline var GRAPHEME_REGIONAL:Int = 5;
	@:noCompletion private static inline var GRAPHEME_L:Int = 6;
	@:noCompletion private static inline var GRAPHEME_V:Int = 7;
	@:noCompletion private static inline var GRAPHEME_T:Int = 8;
	@:noCompletion private static inline var GRAPHEME_LV:Int = 9;
	@:noCompletion private static inline var GRAPHEME_LVT:Int = 10;

	/**
		A code point's Grapheme_Cluster_Break, from its category: spacing marks
		join as marks do, so they share GRAPHEME_EXTEND.
	**/
	@:noCompletion private static function __graphemeBreak(c:Int):Int
	{
		if (c == 0x0D) return GRAPHEME_CR;
		if (c == 0x0A) return GRAPHEME_LF;
		// Two letters are spacing marks too: Thai and Lao vowel sign AM
		if (c == 0x200C || c == 0x200D || c == 0x0E33 || c == 0x0EB3) return GRAPHEME_EXTEND;
		if (c >= 0x1F1E6 && c <= 0x1F1FF) return GRAPHEME_REGIONAL;
		if ((c >= 0x1100 && c <= 0x115F) || (c >= 0xA960 && c <= 0xA97C)) return GRAPHEME_L;
		if ((c >= 0x1160 && c <= 0x11A7) || (c >= 0xD7B0 && c <= 0xD7C6)) return GRAPHEME_V;
		if ((c >= 0x11A8 && c <= 0x11FF) || (c >= 0xD7CB && c <= 0xD7FB)) return GRAPHEME_T;
		if (c >= 0xAC00 && c <= 0xD7A3) return (c - 0xAC00) % 28 == 0 ? GRAPHEME_LV : GRAPHEME_LVT;
		return switch (RegExpUnicode.category(c))
		{
			case RegExpUnicode.CC, RegExpUnicode.CF, RegExpUnicode.ZL, RegExpUnicode.ZP: GRAPHEME_CONTROL;
			case RegExpUnicode.MN, RegExpUnicode.ME: GRAPHEME_EXTEND;
			// Unicode 8.0 leaves a few spacing marks of Myanmar, Tai Tham, Tai Viet and Ahom out of SpacingMark
			case RegExpUnicode.MC: switch (c)
				{
					case 0x102B, 0x102C, 0x1038, 0x1083, 0x108F, 0x1A61, 0x1A63, 0x1A64, 0xAA7B, 0xAA7D, 0x11720, 0x11721: GRAPHEME_OTHER;
					default: (c >= 0x1062 && c <= 0x1064) || (c >= 0x1067 && c <= 0x106D) || (c >= 0x1087 && c <= 0x108C)
						|| (c >= 0x109A && c <= 0x109C) ? GRAPHEME_OTHER : GRAPHEME_EXTEND;
				}
			// An unassigned code point that is default ignorable is a control
			case RegExpUnicode.CN: c == 0x2065 || (c >= 0xFFF0 && c <= 0xFFF8) || (c >= 0xE0000 && c <= 0xE0FFF) ? GRAPHEME_CONTROL : GRAPHEME_OTHER;
			default: GRAPHEME_OTHER;
		}
	}

	/**
		Runs the program from `pc` at `pos`. Gives the end position, or a
		RESULT_ code. In MODE_TOP, OP_MATCH ends the whole match; in
		MODE_SUB it ends the nested run; in MODE_CALL, closing `group` ends
		the subroutine call. The frames the run pushed are left above the
		stack's height at the start, for the caller to keep or undo.
	**/
	@:noCompletion private function __run(startPc:Int, startPos:Int, mode:Int, group:Int):Int
	{
		var code = this.code;
		var chars = __chars;
		var length = __length;
		var base = __top;
		var pc = startPc;
		var pos = startPos;
		while (true)
		{
			var fail = false;
			switch (code[pc])
			{
				case OP_MATCH:
					if (mode == MODE_TOP && (notEmpty || (notEmptyAtStart && __regs[__keep] == __startOffset)) && pos == __regs[__keep])
					{
						fail = true;
					}
					else
					{
						return pos;
					}

				case OP_CHAR:
					if (pos < length && chars[pos] == code[pc + 1])
					{
						pos++;
						pc += 2;
					}
					else
					{
						fail = true;
					}

				case OP_CHARI:
					if (pos < length && (chars[pos] == code[pc + 1] || RegExpUnicode.fold(chars[pos]) == code[pc + 1]))
					{
						pos++;
						pc += 2;
					}
					else
					{
						fail = true;
					}

				case OP_ANY:
					if (pos < length && !__isNewlineAt(pos))
					{
						pos++;
						pc += 2;
					}
					else
					{
						fail = true;
					}

				case OP_ALL:
					if (pos < length)
					{
						pos++;
						pc += 2;
					}
					else
					{
						fail = true;
					}

				case OP_SET:
					if (pos < length && sets[code[pc + 1]].matches(chars[pos]))
					{
						pos++;
						pc += 2;
					}
					else
					{
						fail = true;
					}

				case OP_SPLIT:
					__push(FRAME_CHOICE, code[pc + 2], pos, 0);
					pc = code[pc + 1];

				case OP_SPLIT_ALT:
					__push(FRAME_ALT, code[pc + 2], pos, code[pc + 3]);
					pc = code[pc + 1];

				case OP_ALT_START:
					__push(FRAME_ALT_START, 0, 0, code[pc + 1]);
					pc += 2;

				case OP_JUMP:
					pc = code[pc + 1];

				case OP_OPEN:
					__set(__openBase + code[pc + 1], pos);
					pc += 2;

				case OP_CLOSE:
					var g = code[pc + 1];
					__set(2 * g, __regs[__openBase + g]);
					__set(2 * g + 1, pos);
					if (mode == MODE_CALL && g == group) return pos;
					pc += 2;

				case OP_MARK:
					__set(__markBase + code[pc + 1], pos);
					pc += 2;

				case OP_IF_EMPTY:
					pc = (__regs[__markBase + code[pc + 1]] == pos) ? code[pc + 2] : pc + 3;

				case OP_ASSERT:
					if (__assert(code[pc + 1], pos))
					{
						pc += 2;
					}
					else
					{
						fail = true;
					}

				case OP_BACKREF:
					var matched = __backref(pc, pos);
					if (matched >= 0)
					{
						pos += matched;
						pc += 3 + code[pc + 2];
					}
					else
					{
						fail = true;
					}

				case OP_REPEAT:
					var kind = code[pc + 1];
					var min = code[pc + 2];
					var max = code[pc + 3];
					var item = pc + 4;
					var next = pc + 6;
					if (kind == REPEAT_LAZY)
					{
						var k = 0;
						while (k < min && pos + k < length && __matchItem(item, chars[pos + k], pos + k))
						{
							k++;
						}
						if (k < min)
						{
							fail = true;
						}
						else
						{
							pos += k;
							if (max < 0 || k < max) __push(FRAME_LAZY, pc, pos, k);
							pc = next;
						}
					}
					else
					{
						var k = 0;
						while ((max < 0 || k < max) && pos + k < length && __matchItem(item, chars[pos + k], pos + k))
						{
							k++;
						}
						if (k < min)
						{
							fail = true;
						}
						else
						{
							if (kind == REPEAT_GREEDY && k > min) __push(FRAME_GREEDY, pc, pos, k);
							pos += k;
							pc = next;
						}
					}

				case OP_LOOK:
					var kind = code[pc + 1];
					var end = code[pc + 2];
					var otherwise = code[pc + 3];
					var lookBase = __top;
					var result = __run(pc + 4, pos, MODE_SUB, -1);
					if (result <= RESULT_ABORT && kind != LOOK_NOT_AHEAD) return __pass(result, base);
					var matched = result >= 0;
					if (kind == LOOK_NOT_AHEAD)
					{
						__unwind(lookBase);
						matched = !matched;
					}
					else if (matched)
					{
						__commit(lookBase);
						if (kind == LOOK_ATOMIC) pos = result;
					}
					if (matched)
					{
						pc = end;
					}
					else if (otherwise >= 0)
					{
						pc = otherwise;
					}
					else
					{
						fail = true;
					}

				case OP_LOOKBEHIND:
					var negate = code[pc + 1] == 1;
					var count = code[pc + 2];
					var end = code[pc + 3];
					var otherwise = code[pc + 4];
					var lookBase = __top;
					var matched = false;
					for (i in 0...count)
					{
						var back = code[pc + 5 + 2 * i];
						if (pos - back < 0) continue;
						var result = __run(code[pc + 6 + 2 * i], pos - back, MODE_SUB, -1);
						if (result <= RESULT_ABORT && !negate) return __pass(result, base);
						if (result >= 0)
						{
							matched = true;
							break;
						}
					}
					if (negate)
					{
						__unwind(lookBase);
						matched = !matched;
					}
					else if (matched)
					{
						__commit(lookBase);
					}
					if (matched)
					{
						pc = end;
					}
					else if (otherwise >= 0)
					{
						pc = otherwise;
					}
					else
					{
						fail = true;
					}

				case OP_RECURSE:
					var g = code[pc + 1];
					var looping = false;
					var i = __recursionGroups.length - 1;
					while (i >= 0)
					{
						if (__recursionGroups[i] == g && __recursionPositions[i] == pos)
						{
							looping = true;
							break;
						}
						i--;
					}
					if (looping)
					{
						// PCRE2 gives up the whole match on a recursion that goes round without moving
						return __pass(RESULT_ABORT, base);
					}
					__recursionGroups.push(g);
					__recursionPositions.push(pos);
					var callBase = __top;
					var result = __run(groupStarts[g], pos, g == 0 ? MODE_SUB : MODE_CALL, g);
					__recursionGroups.pop();
					__recursionPositions.pop();
					// The captures of the call go back to what they were before it, as in PCRE2 10.22
					__unwind(callBase);
					if (result == RESULT_ABORT) return __pass(result, base);
					if (result >= 0)
					{
						pos = result;
						pc += 2;
					}
					else
					{
						fail = true;
					}

				case OP_COND:
					var kind = code[pc + 1];
					var value = code[pc + 2];
					var yes = switch (kind)
					{
						case COND_GROUP: __regs[2 * value] >= 0;
						case COND_RECURSION: __recursionGroups.length > 0;
						case COND_RECURSION_GROUP: __recursionGroups.length > 0 && __recursionGroups[__recursionGroups.length - 1] == value;
						case COND_TRUE: true;
						default: false;
					}
					pc = yes ? pc + 4 : code[pc + 3];

				case OP_FAIL:
					fail = true;

				case OP_ACCEPT:
					var count = code[pc + 1];
					for (i in 0...count)
					{
						var g = code[pc + 2 + i];
						__set(2 * g, __regs[__openBase + g]);
						__set(2 * g + 1, pos);
					}
					if (mode == MODE_TOP && (notEmpty || (notEmptyAtStart && __regs[__keep] == __startOffset)) && pos == __regs[__keep])
					{
						fail = true;
					}
					else
					{
						return pos;
					}

				case OP_KEEP:
					__set(__keep, pos);
					pc += 2;

				case OP_NEWLINE:
					var c = pos < length ? chars[pos] : -1;
					if (c == 0x0D)
					{
						pos += (pos + 1 < length && chars[pos + 1] == 0x0A) ? 2 : 1;
						pc += 2;
					}
					else if (c == 0x0A || (bsrUnicode && (c == 0x0B || c == 0x0C || c == 0x85 || c == 0x2028 || c == 0x2029)))
					{
						pos++;
						pc += 2;
					}
					else
					{
						fail = true;
					}

				case OP_GRAPHEME:
					var matched = __graphemeLength(pos);
					if (matched > 0)
					{
						pos += matched;
						pc += 2;
					}
					else
					{
						fail = true;
					}

				case OP_VERB:
					__push(FRAME_VERB, code[pc + 1], code[pc + 2], pos);
					pc += 3;

				default:
					fail = true;
			}

			if (fail)
			{
				// Go back to the last choice
				var stack = __stack;
				var resumed = false;
				while (!resumed)
				{
					if (__top <= base) return RESULT_FAIL;
					var top = __top - 4;
					switch (stack[top])
					{
						case FRAME_UNDO:
							__regs[stack[top + 1]] = stack[top + 2];
							__top = top;

						case FRAME_CHOICE, FRAME_ALT:
							pc = stack[top + 1];
							pos = stack[top + 2];
							__top = top;
							resumed = true;

						case FRAME_ALT_START:
							__top = top;

						case FRAME_GREEDY:
							var at = stack[top + 1];
							var k = stack[top + 3] - 1;
							pos = stack[top + 2] + k;
							if (k > code[at + 2])
							{
								stack[top + 3] = k;
							}
							else
							{
								__top = top;
							}
							pc = at + 6;
							resumed = true;

						case FRAME_LAZY:
							var at = stack[top + 1];
							var from = stack[top + 2];
							var k = stack[top + 3];
							var max = code[at + 3];
							if (from < length && __matchItem(at + 4, chars[from], from))
							{
								k++;
								if (max < 0 || k < max)
								{
									stack[top + 2] = from + 1;
									stack[top + 3] = k;
								}
								else
								{
									__top = top;
								}
								pos = from + 1;
								pc = at + 6;
								resumed = true;
							}
							else
							{
								__top = top;
							}

						default:
							// A verb: going back past it ends this attempt
							__top = top;
							var verb = stack[top + 1];
							if (verb == VERB_COMMIT) return __pass(RESULT_ABORT, base);
							if (verb == VERB_THEN && stack[top + 2] >= 0)
							{
								// Go on with the next alternative of the alternation the verb is in, or past it when there is none
								var target = stack[top + 2];
								while (__top > base)
								{
									var at = __top - 4;
									var tag = stack[at];
									__top = at;
									if (tag == FRAME_UNDO) __regs[stack[at + 1]] = stack[at + 2];
									if (tag == FRAME_ALT && stack[at + 3] == target)
									{
										pc = stack[at + 1];
										pos = stack[at + 2];
										resumed = true;
										break;
									}
									if (tag == FRAME_ALT_START && stack[at + 3] == target) break;
								}
								continue;
							}
							if (verb == VERB_PRUNE || verb == VERB_THEN) return __pass(RESULT_PRUNE, base);
							if (verb == VERB_SKIP)
							{
								__skipTo = stack[top + 3];
								return __pass(RESULT_SKIP, base);
							}
							if (verb == VERB_SKIP_NAME)
							{
								var mark = __findMark(stack[top + 2], base);
								if (mark >= 0)
								{
									__skipTo = mark;
									return __pass(RESULT_SKIP, base);
								}
							}
					}
					if (resumed && ++__steps > matchLimit) return __pass(RESULT_ABORT, base);
				}
			}
		}
		return RESULT_FAIL;
	}

	@:noCompletion private function __findMark(name:Int, base:Int):Int
	{
		var stack = __stack;
		var top = __top - 4;
		while (top >= 0)
		{
			if (stack[top] == FRAME_VERB && stack[top + 1] == VERB_MARK && stack[top + 2] == name) return stack[top + 3];
			top -= 4;
		}
		return -1;
	}

	/**
		Gives a verb's result back to the caller, undoing what this run did.
	**/
	@:noCompletion private function __pass(result:Int, base:Int):Int
	{
		__unwind(base);
		return result;
	}
}
