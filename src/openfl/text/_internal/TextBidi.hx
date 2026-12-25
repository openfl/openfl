package openfl.text._internal;

#if !flash
/**
	The Unicode Bidirectional Algorithm, UAX 9, for the units of a text.

	The levels are those of AIR 32 before a line is made: the line composer sets
	the spaces at the end of a line, and tabs and line ends with the spaces before
	them, back to the level of the paragraph (rule L1).
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.text._internal.TextUnicode)
@SuppressWarnings("checkstyle:FieldDocComment")
class TextBidi
{
	// The classes, by the letters they have in the table below: left to right, right to
	// left, Arabic letter, Arabic and European number, number separator, terminator
	// and common separator, mark that takes the class of what is before it,
	// character without a direction or a width, and explicit formatting character.
	// The others are neutral: O, S for a tab, Q for a line end and W for a space
	private static inline var L:Int = 12;
	private static inline var R:Int = 18;
	private static inline var AL:Int = 1;
	private static inline var AN:Int = 14;
	private static inline var EN:Int = 5;
	private static inline var ES:Int = 16;
	private static inline var ET:Int = 20;
	private static inline var CS:Int = 3;
	private static inline var NSM:Int = 13;
	private static inline var BN:Int = 2;
	private static inline var EXPLICIT:Int = 24;
	private static inline var NEUTRAL:Int = 15;

	private static inline var MAX_DEPTH:Int = 125;
	private static inline var MAX_BRACKETS:Int = 63;

	// The bidirectional class of every character, as runs. See TextUnicode.MARKS
	private static var CLASSES:String = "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";

	// Opening brackets: the first one of a run of pairs that lie next to each other,
	// the distance to its closing one, and the number of pairs
	private static var BRACKETS:Array<Int> = [
		0x28, 1, 1, 0x5B, 2, 1, 0x7B, 2, 1, 0xF3A, 1, 2, 0x169B, 1, 1, 0x2045, 1, 1, 0x207D, 1, 1, 0x208D, 1, 1, 0x2308, 1, 2, 0x2329, 1, 1, 0x2768,
			1, 7, 0x27C5, 1, 1, 0x27E6, 1, 5, 0x2983, 1, 5, 0x298D, 3, 1, 0x298F, -1, 1, 0x2991, 1, 4, 0x29D8, 1, 2, 0x29FC, 1, 1, 0x2E22, 1, 4, 0x2E55,
			1, 4, 0x3008, 1, 5, 0x3014, 1, 4, 0xFE59, 1, 3, 0xFF08, 1, 1, 0xFF3B, 2, 1, 0xFF5B, 2, 1, 0xFF5F, 1, 1, 0xFF62, 1, 1
	];

	// The same for what is mirrored but does not pair, as quotes and comparisons
	private static var MIRRORS:Array<Int> = [
		0x3C, 2, 1, 0xAB, 16, 1, 0x2039, 1, 1, 0x2264, 1, 2, 0x2E02, 1, 2, 0x2E09, 1, 1, 0x2E0C, 1, 1, 0x2E1C, 1, 1, 0x2E20, 1, 1, 0xFE64, 1, 1,
			0xFF1C, 2, 1
	];

	private static var __classes:Array<Int>;
	private static var __closing:Map<Int, Int>;
	private static var __mirrors:Map<Int, Int>;
	private static var __opening:Map<Int, Int>;

	/**
		The level of each unit from `start` up to `end`, by the rules X1 to I2.

		AIR 32 gives a whole block of text to the algorithm at once, so a line end
		is a neutral character here, and does not begin a new paragraph. A caller
		whose paragraphs are independent asks for each one by itself.
	**/
	public static function getLevels(units:Array<Int>, start:Int, end:Int, paragraphLevel:Int):Array<Int>
	{
		var levels:Array<Int> = [];
		var types:Array<Int> = [];
		var plain = true;

		__initialize();

		for (i in start...end)
		{
			var unit = units[i];
			var type:Int;

			if (unit & 0xFC00 == 0xDC00 && i > start && TextUnicode.isSurrogatePair(units, i - 1))
			{
				// the second half of a pair goes with the first one
				type = BN;
			}
			else
			{
				type = TextUnicode.__getClass(__classes, TextUnicode.getCodePoint(units, i));
			}

			if (type == R || type == AL || type == AN || type == EXPLICIT) plain = false;

			types.push(type);
			levels.push(paragraphLevel);
		}

		// There is nothing to do in most texts
		if (plain && paragraphLevel & 1 == 0) return levels;

		// The places of the characters that take part, as BN and the explicit
		// formatting characters are not there for the rules after X9
		var places:Array<Int> = [];
		var closedBy:Map<Int, Int> = new Map();

		__resolveExplicit(units, start, types, levels, paragraphLevel, places, closedBy);

		if (places.length > 0)
		{
			for (sequence in __getSequences(units, start, types, levels, paragraphLevel, places, closedBy))
			{
				__resolveSequence(units, start, sequence, types, levels);
			}
		}

		// What was left out keeps the level of its embedding, as in AIR 32: a soft hyphen or
		// a zero width space in a Hebrew word is at level 0 in an English paragraph, where
		// UAX 9 would have it follow the letter before. The second half of a surrogate pair
		// and the joiners do so. AIR has the joiners at that level too, but it then draws an
		// atom apart from its letter or not at all, which nobody can want
		for (i in 1...types.length)
		{
			if (types[i] == BN && (units[start + i] & 0xFC00 == 0xDC00 || TextUnicode.isMark(units[start + i])))
			{
				levels[i] = levels[i - 1];
			}
		}

		return levels;
	}

	/**
		The character to draw for one in a run from right to left, which is the
		character itself if it has no mirrored one.
	**/
	public static function getMirror(codePoint:Int):Int
	{
		__initialize();

		var mirror = __mirrors.get(codePoint);
		return mirror == null ? codePoint : mirror;
	}

	/**
		The indices of a list of levels in the order they are drawn from left to
		right, by rule L2.
	**/
	public static function getVisualOrder(levels:Array<Int>):Array<Int>
	{
		var order:Array<Int> = [];
		var highest = 0;
		var lowestOdd = 0x3FFFFFFF;

		for (i in 0...levels.length)
		{
			var level = levels[i];

			if (level > highest) highest = level;
			if (level & 1 == 1 && level < lowestOdd) lowestOdd = level;

			order.push(i);
		}

		var level = highest;

		while (level >= lowestOdd)
		{
			var i = 0;

			while (i < levels.length)
			{
				if (levels[i] < level)
				{
					i++;
					continue;
				}

				var first = i;
				while (i < levels.length && levels[i] >= level) i++;

				// Reversing the places of a run keeps those of the runs around it, as
				// a run of a lower level always has all of the runs of a higher one
				var left = first;
				var right = i - 1;

				while (left < right)
				{
					var place = order[left];
					order[left++] = order[right];
					order[right--] = place;
				}
			}

			level--;
		}

		return order;
	}

	/**
		X1 to X8: the levels that embeddings, overrides and isolates give.
	**/
	@:noCompletion private static function __resolveExplicit(units:Array<Int>, start:Int, types:Array<Int>, levels:Array<Int>, paragraphLevel:Int,
			places:Array<Int>, closedBy:Map<Int, Int>):Void
	{
		// The status of the entries of the stack: the level, the class that an override
		// gives to everything in it or 0, and whether it is an isolate
		var stackLevels = [paragraphLevel];
		var stackOverrides = [0];
		var stackIsolates = [false];

		var overflowIsolates = 0;
		var overflowEmbeddings = 0;
		var validIsolates = 0;
		var openIsolates:Array<Int> = [];

		for (i in 0...types.length)
		{
			var top = stackLevels.length - 1;
			var type = types[i];

			levels[i] = stackLevels[top];

			if (type == BN) continue;

			if (type != EXPLICIT)
			{
				if (stackOverrides[top] != 0) types[i] = stackOverrides[top];
				places.push(i);
				continue;
			}

			var code = units[start + i];

			switch (code)
			{
				case 0x202A, 0x202B, 0x202D, 0x202E: // LRE, RLE, LRO, RLO
					var rtl = code == 0x202B || code == 0x202E;
					var level = rtl ? (levels[i] + 1) | 1 : (levels[i] + 2) & ~1;

					if (level <= MAX_DEPTH && overflowIsolates == 0 && overflowEmbeddings == 0)
					{
						stackLevels.push(level);
						stackOverrides.push(code == 0x202D ? L : code == 0x202E ? R : 0);
						stackIsolates.push(false);
						levels[i] = level;
					}
					else if (overflowIsolates == 0)
					{
						overflowEmbeddings++;
					}

				case 0x202C: // PDF
					if (overflowIsolates == 0)
					{
						if (overflowEmbeddings > 0)
						{
							overflowEmbeddings--;
						}
						else if (!stackIsolates[top] && top > 0)
						{
							stackLevels.pop();
							stackOverrides.pop();
							stackIsolates.pop();
						}
					}

				case 0x2069: // PDI
					if (overflowIsolates > 0)
					{
						overflowIsolates--;
					}
					else if (validIsolates > 0)
					{
						overflowEmbeddings = 0;

						while (!stackIsolates[stackIsolates.length - 1])
						{
							stackLevels.pop();
							stackOverrides.pop();
							stackIsolates.pop();
						}

						stackLevels.pop();
						stackOverrides.pop();
						stackIsolates.pop();
						validIsolates--;
					}

					top = stackLevels.length - 1;
					levels[i] = stackLevels[top];
					types[i] = stackOverrides[top] != 0 ? stackOverrides[top] : NEUTRAL;
					places.push(i);

					if (openIsolates.length > 0) closedBy.set(openIsolates.pop(), i);

				default: // LRI, RLI, FSI
					types[i] = stackOverrides[top] != 0 ? stackOverrides[top] : NEUTRAL;
					places.push(i);
					openIsolates.push(i);

					var rtl = code == 0x2067 || (code == 0x2068 && __isFirstStrongRight(units, start + i + 1, start + types.length));
					var level = rtl ? (levels[i] + 1) | 1 : (levels[i] + 2) & ~1;

					if (level <= MAX_DEPTH && overflowIsolates == 0 && overflowEmbeddings == 0)
					{
						validIsolates++;
						stackLevels.push(level);
						stackOverrides.push(0);
						stackIsolates.push(true);
					}
					else
					{
						overflowIsolates++;
					}
			}
		}
	}

	/**
		X10: the characters of one level that follow each other, without what is
		isolated between them. A list has the classes around it before its places.
	**/
	@:noCompletion private static function __getSequences(units:Array<Int>, start:Int, types:Array<Int>, levels:Array<Int>, paragraphLevel:Int,
			places:Array<Int>, closedBy:Map<Int, Int>):Array<Array<Int>>
	{
		var sequences:Array<Array<Int>> = [];
		var continued:Map<Int, Array<Int>> = new Map();
		var isolates = false;

		for (key in closedBy.keys())
		{
			isolates = true;
			break;
		}

		var i = 0;

		while (i < places.length)
		{
			var level = levels[places[i]];
			var sequence = isolates ? continued.get(places[i]) : null;

			if (sequence == null)
			{
				var before = i > 0 ? levels[places[i - 1]] : paragraphLevel;
				sequence = [(before > level ? before : level) & 1 == 1 ? R : L, 0];
				sequences.push(sequence);
			}

			while (i < places.length && levels[places[i]] == level)
			{
				sequence.push(places[i++]);
			}

			var after = i < places.length ? levels[places[i]] : paragraphLevel;
			var last = places[i - 1];

			if (isolates && closedBy.exists(last))
			{
				continued.set(closedBy.get(last), sequence);
			}
			else if (units[start + last] >= 0x2066 && units[start + last] <= 0x2068)
			{
				// an isolate that nothing closes goes on to the end of the paragraph
				after = paragraphLevel;
			}

			sequence[1] = (after > level ? after : level) & 1 == 1 ? R : L;
		}

		return sequences;
	}

	/**
		W1 to W7, N0 to N2, I1 and I2 for one sequence.
	**/
	@:noCompletion private static function __resolveSequence(units:Array<Int>, start:Int, sequence:Array<Int>, types:Array<Int>, levels:Array<Int>):Void
	{
		var sos = sequence.shift();
		var eos = sequence.shift();
		var length = sequence.length;
		var level = levels[sequence[0]];
		var embedding = level & 1 == 1 ? R : L;

		// W1 to W3, and the change of European numbers after Arabic letters
		var marks:Array<Bool> = [];
		var previous = sos;
		var strong = sos;

		for (i in 0...length)
		{
			var place = sequence[i];
			var type = types[place];

			marks.push(type == NSM);

			if (type == NSM)
			{
				type = previous;
			}

			previous = type;

			if (type == EN && strong == AL)
			{
				type = AN;
			}
			else if (type == L || type == R || type == AL)
			{
				strong = type;
			}

			types[place] = type;
		}

		// W4 and W5. AL is still told from R, but no rule from here on asks for it
		for (i in 0...length)
		{
			var type = types[sequence[i]];

			if (type == ES || type == CS)
			{
				var before = i > 0 ? types[sequence[i - 1]] : NEUTRAL;
				var after = i + 1 < length ? types[sequence[i + 1]] : NEUTRAL;

				if (before == after && (before == EN || (before == AN && type == CS)))
				{
					types[sequence[i]] = before;
				}
			}
		}

		var i = 0;

		while (i < length)
		{
			if (types[sequence[i]] != ET)
			{
				i++;
				continue;
			}

			var first = i;
			while (i < length && types[sequence[i]] == ET) i++;

			if ((first > 0 && types[sequence[first - 1]] == EN) || (i < length && types[sequence[i]] == EN))
			{
				for (j in first...i) types[sequence[j]] = EN;
			}
		}

		// W6 and W7
		strong = sos;

		for (place in sequence)
		{
			switch (types[place])
			{
				case L:
					strong = L;
				case R, AL:
					types[place] = R;
					strong = R;
				case EN:
					if (strong == L) types[place] = L;
				case AN:
				default:
					types[place] = NEUTRAL;
			}
		}

		__resolveBrackets(units, start, sequence, types, marks, sos, embedding);

		// N1 and N2
		i = 0;

		while (i < length)
		{
			if (types[sequence[i]] != NEUTRAL)
			{
				i++;
				continue;
			}

			var first = i;
			while (i < length && types[sequence[i]] == NEUTRAL) i++;

			var before = first > 0 ? __getDirection(types[sequence[first - 1]]) : sos;
			var after = i < length ? __getDirection(types[sequence[i]]) : eos;

			for (j in first...i) types[sequence[j]] = before == after ? before : embedding;
		}

		// I1 and I2
		for (place in sequence)
		{
			var type = types[place];

			if (level & 1 == 0)
			{
				levels[place] = type == R ? level + 1 : type == L ? level : level + 2;
			}
			else
			{
				levels[place] = type == R ? level : level + 1;
			}
		}
	}

	/**
		N0: a pair of brackets takes the direction of the paragraph if there is some
		of that in it, or the other one if that is all there is and it is also before.
	**/
	@:noCompletion private static function __resolveBrackets(units:Array<Int>, start:Int, sequence:Array<Int>, types:Array<Int>, marks:Array<Bool>, sos:Int,
			embedding:Int):Void
	{
		var stack:Array<Int> = [];
		var expected:Array<Int> = [];
		var pairs:Array<Array<Int>> = [];

		for (i in 0...sequence.length)
		{
			var place = sequence[i];
			if (types[place] != NEUTRAL) continue;

			var code = units[start + place];
			if (code < 0x28) continue;

			// U+2329 and U+232A are the same as U+3008 and U+3009
			if (code == 0x2329 || code == 0x232A) code += 0x3008 - 0x2329;

			var closing = __closing.get(code);

			if (closing != null)
			{
				if (stack.length == MAX_BRACKETS) return;

				stack.push(i);
				expected.push(closing);
			}
			else if (stack.length > 0 && __opening.exists(code))
			{
				var j = expected.lastIndexOf(code);

				if (j != -1)
				{
					pairs.push([stack[j], i]);
					stack.splice(j, stack.length);
					expected.splice(j, expected.length);
				}
			}
		}

		if (pairs.length == 0) return;

		pairs.sort(function(a, b) return a[0] - b[0]);

		for (pair in pairs)
		{
			var direction = 0;

			for (i in pair[0] + 1...pair[1])
			{
				var type = __getDirection(types[sequence[i]]);

				if (type == embedding)
				{
					direction = embedding;
					break;
				}
				else if (type != NEUTRAL)
				{
					direction = type;
				}
			}

			if (direction == 0) continue;

			if (direction != embedding)
			{
				var before = sos;
				var i = pair[0] - 1;

				while (i >= 0)
				{
					var type = __getDirection(types[sequence[i--]]);

					if (type != NEUTRAL)
					{
						before = type;
						break;
					}
				}

				if (before != direction) direction = embedding;
			}

			for (i in pair)
			{
				types[sequence[i]] = direction;

				// marks on the bracket go with it
				var j = i + 1;

				while (j < sequence.length && marks[j])
				{
					types[sequence[j++]] = direction;
				}
			}
		}
	}

	// Numbers count as right to left for the neutral characters beside them
	@:noCompletion private static inline function __getDirection(type:Int):Int
	{
		return type == EN || type == AN ? R : type;
	}

	/**
		P2 and P3 for an isolate that takes its direction from what is in it.
	**/
	@:noCompletion private static function __isFirstStrongRight(units:Array<Int>, start:Int, end:Int):Bool
	{
		var depth = 0;
		var i = start;

		while (i < end)
		{
			var unit = units[i];

			if (unit >= 0x2066 && unit <= 0x2068)
			{
				depth++;
			}
			else if (unit == 0x2069)
			{
				if (depth-- == 0) return false;
			}
			else if (depth == 0)
			{
				var type = TextUnicode.__getClass(__classes, TextUnicode.getCodePoint(units, i));

				if (type == L) return false;
				if (type == R || type == AL) return true;
				if (TextUnicode.isSurrogatePair(units, i)) i++;
			}

			i++;
		}

		return false;
	}

	@:noCompletion private static function __initialize():Void
	{
		if (__classes != null) return;

		__closing = new Map();
		__opening = new Map();
		__mirrors = new Map();

		for (list in [BRACKETS, MIRRORS])
		{
			var i = 0;

			while (i < list.length)
			{
				for (j in 0...list[i + 2])
				{
					var open = list[i] + 2 * j;
					var close = open + list[i + 1];

					__mirrors.set(open, close);
					__mirrors.set(close, open);

					if (list == BRACKETS)
					{
						__closing.set(open, close);
						__opening.set(close, open);
					}
				}

				i += 3;
			}
		}

		__classes = TextUnicode.__readTable(CLASSES);
	}
}
#end
