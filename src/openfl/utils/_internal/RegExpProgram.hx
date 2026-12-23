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
	public static inline var OP_ALT_LAST:Int = 25;
	public static inline var OP_SPLIT_ALT:Int = 26;

	public static inline var LOOK_POSITIVE:Int = 0;
	public static inline var LOOK_NEGATIVE:Int = 1;
	public static inline var LOOK_ATOMIC:Int = 2;

	// An atomic group that is an unlimited possessive repeat: see __commit()
	public static inline var LOOK_POSSESSIVE:Int = 3;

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

	// The most repeats of `*`, `+` and `{n,}`: more than any subject holds
	public static inline var UNLIMITED:Int = 0x3FFFFFFF;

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

	// What a run gives back when it does not end at a position. Those from
	// RESULT_COMMIT down are verbs, which end more than the run
	@:noCompletion private static inline var RESULT_FAIL:Int = -1;
	@:noCompletion private static inline var RESULT_ERROR:Int = -2;
	@:noCompletion private static inline var RESULT_ACCEPT:Int = -3;
	@:noCompletion private static inline var RESULT_COMMIT:Int = -4;
	@:noCompletion private static inline var RESULT_PRUNE:Int = -5;
	@:noCompletion private static inline var RESULT_SKIP:Int = -6;
	@:noCompletion private static inline var RESULT_SKIP_NAME:Int = -7;
	@:noCompletion private static inline var RESULT_THEN:Int = -8;

	@:noCompletion private static inline var MODE_TOP:Int = 0;
	@:noCompletion private static inline var MODE_SUB:Int = 1;
	@:noCompletion private static inline var MODE_CALL:Int = 2;

	@:noCompletion private static inline var FRAME_UNDO:Int = 0;
	@:noCompletion private static inline var FRAME_CHOICE:Int = 1;
	@:noCompletion private static inline var FRAME_GREEDY:Int = 2;
	@:noCompletion private static inline var FRAME_LAZY:Int = 3;
	@:noCompletion private static inline var FRAME_VERB:Int = 4;
	@:noCompletion private static inline var FRAME_ALT:Int = 5;
	@:noCompletion private static inline var FRAME_ALT_LAST:Int = 6;

	// This and higher ones, one for each group: what the group held before it was opened, and where it was open
	// before. It gets that back when every way through the group has failed
	@:noCompletion private static inline var FRAME_GROUP:Int = 7;

	/**
		PCRE2's default match limit: past this many steps back and calls of
		groups from one start, the match fails, as Flash Player's does. PCRE2
		counts the calls of its own matching function, which is near this count
		but not equal to it.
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
	public var firstUnit:Int;
	public var firstCaseless:Bool;
	public var noStartOptimize:Bool;
	public var matchLimit:Int;
	public var markNames:Array<String>;

	/**
		After a successful `exec()`: the start and end of each group, group 0
		being the whole match, as code point indexes. A group that did not
		take part starts at -1.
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
	@:noCompletion private var __highest:Int;
	@:noCompletion private var __startOffset:Int;
	@:noCompletion private var __steps:Int;
	@:noCompletion private var __skipTo:Int;
	@:noCompletion private var __skipName:Int;
	@:noCompletion private var __skipCount:Int;
	@:noCompletion private var __skipIgnored:Int;
	@:noCompletion private var __thenAt:Int;
	@:noCompletion private var __acceptedAt:Int;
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
		noStartOptimize = false;
		matchLimit = MATCH_LIMIT;
		markNames = [];
		__stack = [];
	}

	/**
		Looks for a match that starts at code point `start` or later. On
		success, `captures` holds the groups.
	**/
	public function exec(subject:RegExpSubject, start:Int):Bool
	{
		captures = null;
		var length = subject.length;
		if (start < 0 || start > length || matchLimit < 2) return false;
		__subject = subject;
		__chars = subject.chars;
		__length = length;
		__startOffset = start;
		__openBase = 2 * (groupCount + 1);
		__markBase = __openBase + groupCount + 1;
		__keep = __markBase + registerCount;
		// The highest group captured: what a group above it holds was left by a way that failed, and does not count
		__highest = __keep + 1;
		__regs = [for (i in 0...__highest + 1) -1];
		// Group -1 stands for the pattern itself, outside every call
		__recursionGroups = [-1];
		__recursionPositions = [-1];
		__skipIgnored = 0;
		var chars = __chars;
		var pos = start;
		var found = false;
		var first = noStartOptimize ? -1 : firstUnit;
		var other = firstCaseless ? RegExpUnicode.otherCase(first) : first;
		while (pos <= length)
		{
			if (first >= 0)
			{
				// Start only where the first byte is, as PCRE2 does
				while (pos < length)
				{
					var unit = leadUnit(chars[pos]);
					if (unit == first || unit == other) break;
					pos++;
				}
			}
			__regs[__keep] = pos;
			__regs[__highest] = 0;
			__top = 0;
			// PCRE2 counts two for a match that never steps back
			__steps = 2;
			__skipCount = 0;
			var end = __run(0, pos, MODE_TOP, 0);
			if (end == RESULT_ACCEPT) end = __acceptedAt;
			if (end >= 0)
			{
				var regs = __regs;
				captures = [regs[__keep], end];
				for (group in 1...groupCount + 1)
				{
					var from = __isCaptured(group) ? regs[2 * group] : -1;
					var to = regs[2 * group + 1];
					captures.push(from);
					// Flash Player gives a group that starts after its end, see __repeatedLength(), all the text from there
					captures.push(to < from ? length : to);
				}
				found = true;
				break;
			}
			if (end == RESULT_ERROR || end == RESULT_COMMIT) break;
			if (end == RESULT_SKIP_NAME)
			{
				// No mark has the name: PCRE2 tries the same start again without the (*SKIP:name)
				__skipIgnored = __skipCount;
			}
			else
			{
				__skipIgnored = 0;
				pos = end == RESULT_SKIP && __skipTo > pos ? __skipTo : pos + 1;
			}
			if (anchored) break;
			// A start between CR and LF moves past the LF when the pattern matches neither, as PCRE2 does
			if (pos > start && chars[pos - 1] == 0x0D && chars[pos] == 0x0A && !hasCROrLF
				&& (newline == NEWLINE_ANY || newline == NEWLINE_ANYCRLF || newline == NEWLINE_CRLF))
			{
				pos++;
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
		__push(FRAME_UNDO, register, __regs[register], 0);
		__regs[register] = value;
	}

	/**
		Undoes the register changes of the frames above `base` and drops them.
		The groups keep what they hold: in PCRE2 10.22 only a group that has
		failed in every way gets back what it held before, not one that a verb
		or the end of an assertion leaves.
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
		restores them. Those that restore groups stay only with `groups`: after
		an assertion or a possessive repeat PCRE2 10.22 does not go back to them.
	**/
	@:noCompletion private function __commit(base:Int, groups:Bool):Void
	{
		var stack = __stack;
		var write = base;
		var read = base;
		var top = __top;
		while (read < top)
		{
			if (stack[read] == FRAME_UNDO || (groups && stack[read] >= FRAME_GROUP))
			{
				for (i in 0...4)
				{
					stack[write + i] = stack[read + i];
				}
				write += 4;
			}
			read += 4;
		}
		__top = write;
	}

	/**
		Ends group `group` at `pos`.
	**/
	@:noCompletion private function __capture(group:Int, pos:Int):Void
	{
		var highest = __regs[__highest];
		if (group > highest)
		{
			for (i in 2 * highest + 2...2 * group)
			{
				__regs[i] = -1;
			}
			__set(__highest, group);
		}
		__regs[2 * group] = __regs[__openBase + group];
		__regs[2 * group + 1] = pos;
	}

	@:noCompletion private function __isCaptured(group:Int):Bool
	{
		return group <= __regs[__highest] && __regs[2 * group] >= 0;
	}

	@:noCompletion private inline function __newlineLength(pos:Int):Int
	{
		return newlineLength(newline, __chars, pos);
	}

	/**
		The length of the newline that starts at `pos` in `chars`, by a
		NEWLINE_ convention, or 0. `chars` is a RegExpSubject's.
	**/
	public static function newlineLength(newline:Int, chars:Array<Int>, pos:Int):Int
	{
		var c = chars[pos];
		if (c > 0x0D && c != 0x85 && c != 0x2028 && c != 0x2029) return 0;
		var crlf = c == 0x0D && chars[pos + 1] == 0x0A;
		return switch (newline)
		{
			case NEWLINE_CR: c == 0x0D ? 1 : 0;
			case NEWLINE_LF: c == 0x0A ? 1 : 0;
			case NEWLINE_CRLF: crlf ? 2 : 0;
			case NEWLINE_ANYCRLF: crlf ? 2 : (c == 0x0D || c == 0x0A) ? 1 : 0;
			default: crlf ? 2 : c >= 0x0A ? 1 : 0;
		}
	}

	/**
		The first byte of a code point in UTF-8, which is what Flash Player's
		strings hold.
	**/
	public static inline function leadUnit(c:Int):Int
	{
		return c < 0x80 ? c : c < 0x800 ? 0xC0 | (c >> 6) : c < 0x10000 ? 0xE0 | (c >> 12) : 0xF0 | (c >> 18);
	}

	/**
		How many bytes a code point takes in UTF-8.
	**/
	public static function unitCount(c:Int):Int
	{
		return c < 0x80 ? 1 : c < 0x800 ? 2 : c < 0x10000 ? 3 : 4;
	}

	/**
		Whether a newline ends just before `pos`, which is not the start.
	**/
	@:noCompletion private function __wasNewline(pos:Int):Bool
	{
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
		return pos >= 0 && RegExpCharSet.isWord(__chars[pos]);
	}

	@:noCompletion private function __assert(kind:Int, pos:Int):Bool
	{
		return switch (kind)
		{
			case ASSERT_SUBJECT_START: pos == 0;
			case ASSERT_LINE_START: pos == 0 || (pos < __length && __wasNewline(pos));
			case ASSERT_SUBJECT_END: pos == __length;
			case ASSERT_END_OR_FINAL_NEWLINE: pos + __newlineLength(pos) == __length;
			case ASSERT_LINE_END: pos == __length || __newlineLength(pos) > 0;
			case ASSERT_START_OFFSET: pos == __startOffset;
			case ASSERT_WORD_BOUNDARY: __isWordAt(pos - 1) != __isWordAt(pos);
			case ASSERT_NOT_WORD_BOUNDARY: __isWordAt(pos - 1) == __isWordAt(pos);
			case ASSERT_WORD_START: !__isWordAt(pos - 1) && __isWordAt(pos);
			// ASSERT_WORD_END
			default: __isWordAt(pos - 1) && !__isWordAt(pos);
		}
	}

	/**
		Whether the one-character instruction at `pc` matches what is at
		`pos`, which may be the end.
	**/
	@:noCompletion private function __matchItem(pc:Int, pos:Int):Bool
	{
		var c = __chars[pos];
		return switch (code[pc])
		{
			case OP_CHAR: c == code[pc + 1];
			case OP_CHARI: RegExpUnicode.fold(c) == code[pc + 1];
			case OP_ANY: c >= 0 && __newlineLength(pos) == 0;
			case OP_ALL: c >= 0;
			default: c >= 0 && sets[code[pc + 1]].matches(c);
		}
	}

	/**
		The length of the back-reference to the first set group of `count`
		groups at `pc` that matches at `pos`: 0 when none of them is set, as
		PCRE2_MATCH_UNSET_BACKREF has it, -1 when the set one does not match.
	**/
	@:noCompletion private function __backref(pc:Int, pos:Int):Int
	{
		for (i in 0...code[pc + 2])
		{
			var group = code[pc + 3 + i];
			if (__isCaptured(group)) return __repeatedLength(__regs[2 * group], __regs[2 * group + 1], pos, code[pc + 1] == 1);
		}
		return 0;
	}

	/**
		The length of the text from `start` to `end` when the same text is at
		`pos`, or less than 0. After a (*THEN) in a loop a group can start
		after its end, as in PCRE2 10.22: with the i flag that is an empty
		text, and without it one that is nowhere.
	**/
	@:noCompletion private function __repeatedLength(start:Int, end:Int, pos:Int, caseless:Bool):Int
	{
		var chars = __chars;
		for (i in 0...end - start)
		{
			var a = chars[start + i];
			var b = chars[pos + i];
			if (a != b && (!caseless || RegExpUnicode.fold(a) != RegExpUnicode.fold(b))) return -1;
		}
		return caseless && end < start ? 0 : end - start;
	}

	/**
		The length of an extended grapheme cluster at `pos`, by the rules of
		Unicode 8.0 (UAX #29) that PCRE2 10.22 follows: CR LF stay together,
		a control stands alone, Hangul jamo join into syllables, regional
		indicators join, and marks and joiners join anything else before them.
		0 at the end.
	**/
	@:noCompletion private function __graphemeLength(pos:Int):Int
	{
		if (pos >= __length) return 0;
		var chars = __chars;
		var previous = __graphemeBreak(chars[pos]);
		var length = 1;
		while (true)
		{
			var next = __graphemeBreak(chars[pos + length]);
			var join = switch (previous)
			{
				case GRAPHEME_CR: next == GRAPHEME_LF;
				case GRAPHEME_LF, GRAPHEME_CONTROL: false;
				default:
					switch (next)
					{
						// PCRE2 10.22's table has no mark join a regional indicator
						case GRAPHEME_EXTEND: previous != GRAPHEME_REGIONAL;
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
			// Unicode 8.0 leaves a few spacing marks of Myanmar, Tai Tham and Tai Viet out of SpacingMark
			case RegExpUnicode.MC: switch (c)
				{
					case 0x102B, 0x102C, 0x1038, 0x1083, 0x108F, 0x1A61, 0x1A63, 0x1A64, 0xAA7B, 0xAA7D: GRAPHEME_OTHER;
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
		the subroutine call, and OP_MATCH that of the whole pattern, group 0.
		The frames the run pushed are left above the stack's height at the
		start, for the caller to keep or undo, when it gives a position or
		RESULT_ACCEPT; any other result has undone them.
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
			// The result of a nested run that ends more than that run
			var verb = RESULT_FAIL;
			switch (code[pc])
			{
				case OP_MATCH:
					if (mode == MODE_TOP && __refusesEmpty(pos))
					{
						fail = true;
					}
					else
					{
						return pos;
					}

				case OP_CHAR:
					if (chars[pos] == code[pc + 1])
					{
						pos++;
						pc += 2;
					}
					else
					{
						fail = true;
					}

				case OP_CHARI:
					if (RegExpUnicode.fold(chars[pos]) == code[pc + 1])
					{
						pos++;
						pc += 2;
					}
					else
					{
						fail = true;
					}

				case OP_ANY:
					if (pos < length && __newlineLength(pos) == 0)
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

				case OP_ALT_LAST:
					__push(FRAME_ALT_LAST, code[pc + 1], 0, code[pc + 2]);
					pc += 3;

				case OP_JUMP:
					pc = code[pc + 1];

				case OP_OPEN:
					var g = code[pc + 1];
					__push(FRAME_GROUP + g, __regs[2 * g], __regs[2 * g + 1], __regs[__openBase + g]);
					__regs[__openBase + g] = pos;
					pc += 2;

				case OP_CLOSE:
					var g = code[pc + 1];
					if (mode == MODE_CALL && g == group) return pos;
					__capture(g, pos);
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
						while (k < min && __matchItem(item, pos + k))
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
							if (k < max) __push(FRAME_LAZY, pc, pos, k);
							pc = next;
						}
					}
					else
					{
						var k = 0;
						while (k < max && __matchItem(item, pos + k))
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

				case OP_LOOK, OP_LOOKBEHIND:
					var kind = code[pc + 1];
					var otherwise = code[pc + 3];
					var lookBase = __top;
					var keep = __regs[__keep];
					var result = code[pc] == OP_LOOK ? __run(pc + 4, pos, MODE_SUB, 0) : __runBehind(pc, pos);
					if (result == RESULT_ERROR) return __pass(result, base);
					// An (*ACCEPT) in an atomic group ends what is around the group as well
					if (result == RESULT_ACCEPT && kind >= LOOK_ATOMIC) return result;
					// A verb that leaves a negative assertion makes it true
					if ((result >= 0 || result == RESULT_ACCEPT) != (kind == LOOK_NEGATIVE))
					{
						__commit(lookBase, kind == LOOK_ATOMIC);
						if (kind >= LOOK_ATOMIC) pos = result;
						// A \K in the condition of a conditional group does nothing
						if (otherwise != -1) __set(__keep, keep);
						pc = code[pc + 2];
					}
					else
					{
						__unwind(lookBase);
						if (otherwise != -1 && (kind == LOOK_NEGATIVE || result == RESULT_FAIL || result == RESULT_THEN))
						{
							pc = otherwise;
						}
						else
						{
							fail = true;
							if (kind != LOOK_NEGATIVE) verb = result;
						}
					}

				case OP_RECURSE:
					if (++__steps > matchLimit) return __pass(RESULT_ERROR, base);
					var g = code[pc + 1];
					for (i in 0...__recursionGroups.length)
					{
						// PCRE2 gives up the whole match on a recursion that goes round without moving
						if (__recursionGroups[i] == g && __recursionPositions[i] == pos) return __pass(RESULT_ERROR, base);
					}
					__recursionGroups.push(g);
					__recursionPositions.push(pos);
					var callBase = __top;
					var groups = __regs.slice(0, __markBase);
					var result = __run(groupStarts[g], pos, MODE_CALL, g);
					__recursionGroups.pop();
					__recursionPositions.pop();
					// The groups go back to what they held before the call, as in PCRE2 10.22, but not a \K
					var keep = __regs[__keep];
					__unwind(callBase);
					for (i in 0...__markBase)
					{
						__regs[i] = groups[i];
					}
					if (result == RESULT_ERROR) return __pass(result, base);
					if (result == RESULT_ACCEPT) result = __acceptedAt;
					if (result >= 0)
					{
						__set(__keep, keep);
						pos = result;
						pc += 2;
					}
					else
					{
						// No verb leaves a call: it only fails
						fail = true;
					}

				case OP_COND:
					var count = code[pc + 3];
					var yes = __condition(pc, count);
					pc = yes ? pc + 4 + count : code[pc + 2];

				case OP_ACCEPT:
					var count = code[pc + 2];
					for (i in 0...count)
					{
						__capture(code[pc + 3 + i], pos);
					}
					if (code[pc + 1] == 0 && __recursionGroups.length == 1 && __refusesEmpty(pos))
					{
						fail = true;
					}
					else
					{
						__acceptedAt = pos;
						return RESULT_ACCEPT;
					}

				case OP_KEEP:
					__set(__keep, pos);
					pc += 2;

				case OP_NEWLINE:
					var c = chars[pos];
					if (c == 0x0D)
					{
						pos += chars[pos + 1] == 0x0A ? 2 : 1;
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
					// A (*SKIP:name) whose mark was not found is left out when its start is tried again
					if (code[pc + 1] != VERB_SKIP_NAME || ++__skipCount > __skipIgnored)
					{
						__push(FRAME_VERB, code[pc + 1], code[pc + 2], pos);
					}
					pc += 3;

				default:
					// OP_FAIL
					fail = true;
			}

			if (fail)
			{
				// Go back to the last choice
				var stack = __stack;
				var resumed = false;
				while (!resumed)
				{
					if (verb != RESULT_FAIL)
					{
						// Only a (*THEN) in an alternation of this run goes no further than the run
						if (verb == RESULT_SKIP_NAME && __findMark(base)) verb = RESULT_SKIP;
						if (verb != RESULT_THEN || !__toAlternative(base, mode == MODE_CALL ? group : -2))
						{
							return __pass(verb, base);
						}
						verb = RESULT_FAIL;
					}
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

						case FRAME_ALT_LAST:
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
							if (__matchItem(at + 4, from))
							{
								k++;
								if (k < max)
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

						case tag if (tag >= FRAME_GROUP):
							var g = tag - FRAME_GROUP;
							__regs[2 * g] = stack[top + 1];
							__regs[2 * g + 1] = stack[top + 2];
							__regs[__openBase + g] = stack[top + 3];
							__top = top;

						default:
							// A verb: going back past it ends more than one choice
							__top = top;
							switch (stack[top + 1])
							{
								case VERB_COMMIT:
									verb = RESULT_COMMIT;
								case VERB_PRUNE:
									verb = RESULT_PRUNE;
								case VERB_SKIP:
									verb = RESULT_SKIP;
									__skipTo = stack[top + 3];
								case VERB_SKIP_NAME:
									verb = RESULT_SKIP_NAME;
									__skipName = stack[top + 2];
								case VERB_THEN:
									verb = RESULT_THEN;
									__thenAt = stack[top + 2];
								default:
							}
					}
					if (resumed && ++__steps > matchLimit) return __pass(RESULT_ERROR, base);
				}
			}
		}
		return RESULT_FAIL;
	}

	/**
		Tries the alternatives of the lookbehind at `pc`, each from as far
		before `pos` as it is long.
	**/
	@:noCompletion private function __runBehind(pc:Int, pos:Int):Int
	{
		var result = RESULT_FAIL;
		for (i in 0...code[pc + 4])
		{
			var from = pos - code[pc + 5 + 2 * i];
			if (from < 0) continue;
			result = __run(code[pc + 6 + 2 * i], from, MODE_SUB, 0);
			// A (*THEN) goes on with the next alternative when the lookbehind has several
			if (result == RESULT_THEN && code[pc + 4] > 1) result = RESULT_FAIL;
			if (result != RESULT_FAIL) break;
		}
		return result;
	}

	/**
		Whether a match that ends at `pos` is an empty one the pattern refuses,
		by `(*NOTEMPTY)` or `(*NOTEMPTY_ATSTART)`.
	**/
	@:noCompletion private function __refusesEmpty(pos:Int):Bool
	{
		return pos == __regs[__keep] && (notEmpty || (notEmptyAtStart && pos == __startOffset));
	}

	/**
		Whether the condition of the conditional group at `pc`, which names
		`count` groups, holds.
	**/
	@:noCompletion private function __condition(pc:Int, count:Int):Bool
	{
		var called = __recursionGroups[__recursionGroups.length - 1];
		switch (code[pc + 1])
		{
			case COND_TRUE:
				return true;
			case COND_RECURSION:
				return called >= 0;
			case COND_GROUP:
				for (i in 0...count)
				{
					if (__isCaptured(code[pc + 4 + i])) return true;
				}
			case COND_RECURSION_GROUP:
				for (i in 0...count)
				{
					if (called == code[pc + 4 + i]) return true;
				}
			default:
		}
		return false;
	}

	/**
		Looks among the frames above `base` for the mark that `__skipName`
		names, and sets `__skipTo` to where it was.
	**/
	@:noCompletion private function __findMark(base:Int):Bool
	{
		var stack = __stack;
		var top = __top - 4;
		while (top >= base)
		{
			if (stack[top] == FRAME_VERB && stack[top + 1] == VERB_MARK && stack[top + 2] == __skipName)
			{
				__skipTo = stack[top + 3];
				return true;
			}
			top -= 4;
		}
		return false;
	}

	/**
		Undoes the frames above `base` down to the alternative a (*THEN) ends,
		leaving it on top, so that the next step back goes on with the next
		one, if there is one. As in PCRE2 10.22 it is the innermost that ends
		after the (*THEN), which in a loop may be one of an earlier turn. False
		when this run has none, or it is one of `own`, the group this run calls,
		whose call then fails.
	**/
	@:noCompletion private function __toAlternative(base:Int, own:Int):Bool
	{
		var stack = __stack;
		while (__top > base)
		{
			var top = __top - 4;
			var tag = stack[top];
			if ((tag == FRAME_ALT || tag == FRAME_ALT_LAST) && stack[top + 1] > __thenAt) return stack[top + 3] != own;
			if (tag == FRAME_UNDO) __regs[stack[top + 1]] = stack[top + 2];
			__top = top;
		}
		return false;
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
