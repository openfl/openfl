package openfl.utils;

#if !flash
import openfl.errors.TypeError;
import openfl.utils._internal.RegExpCompiler;
import openfl.utils._internal.RegExpProgram;
import openfl.utils._internal.RegExpSubject;

/**
	The RegExp class lets you work with regular expressions, which are
	patterns that you can use to search strings and to replace text in them.

	You create a RegExp object with the `new RegExp()` constructor, from a
	pattern and a string of flags:

	```haxe
	var pattern = new RegExp("test-\\d", "i");
	```

	OpenFL's RegExp gives the answers of Flash Player's, on every target: the
	same syntax, the same matches, the same groups, and the same rules for
	`lastIndex`. Flash Player's engine is PCRE2 with Unicode properties, so
	`\d`, `\w`, `\s`, `\b` and case-insensitive matching follow Unicode, and
	positions are counted in Unicode characters. A pattern the engine cannot
	compile does not throw: every later search finds nothing.

	The flags are `g` (global), `i` (ignoreCase), `m` (multiline), `s`
	(dotall) and `x` (extended); any other character is ignored.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class RegExp
{
	@:noCompletion private static var __cache:Map<String, RegExpProgram> = new Map();
	@:noCompletion private static var __cacheSize:Int = 0;

	/**
		Specifies whether the dot character (.) in a regular expression
		pattern matches new-line characters. Use the `s` flag when
		constructing a regular expression to set `dotall = true`.
	**/
	public var dotall(get, never):Bool;

	/**
		Specifies whether to use extended mode for the regular expression.
		When a RegExp object is in extended mode, white space characters in
		the constructor string are ignored, and `#` starts a comment that
		runs to the end of the line. This allows more readable patterns. Use
		the `x` flag when constructing a regular expression to set
		`extended = true`.
	**/
	public var extended(get, never):Bool;

	/**
		Specifies whether to use global matching for the regular expression.
		When `global == true`, `exec()` and `test()` start at `lastIndex` and
		set it after a match is found. Use the `g` flag when constructing a
		regular expression to set `global = true`.
	**/
	public var global(get, never):Bool;

	/**
		Specifies whether the regular expression ignores case. Use the `i`
		flag when constructing a regular expression to set
		`ignoreCase = true`.
	**/
	public var ignoreCase(get, never):Bool;

	/**
		Specifies the index position in the string at which to start the next
		search. This property affects the `exec()` and `test()` methods of a
		global regular expression; searches for the `match()`, `replace()`
		and `search()` methods of the String class start at the beginning of
		the string.

		When `exec()` or `test()` finds a match and the `g` (global) flag is
		set, it sets `lastIndex` to the position after the match, and when it
		finds none, to 0. Without the `g` flag, `lastIndex` is neither used
		nor changed. Positions are counted in Unicode characters.
	**/
	public var lastIndex(get, set):Int;

	/**
		Specifies whether the `m` (multiline) flag is set. If it is set, the
		caret (`^`) and dollar sign (`$`) in a regular expression match
		after and before new lines. Use the `m` flag when constructing a
		regular expression to set `multiline = true`.
	**/
	public var multiline(get, never):Bool;

	/**
		Specifies the pattern portion of the regular expression.
	**/
	public var source(get, never):String;

	@:noCompletion private var __source:String;
	@:noCompletion private var __global:Bool;
	@:noCompletion private var __options:Int;
	@:noCompletion private var __lastIndex:Int;
	@:noCompletion private var __program:RegExpProgram;
	@:noCompletion private var __namedGroups:Bool;
	@:noCompletion private var __subject:RegExpSubject;

	/**
		Lets you construct a regular expression from two strings. One string
		defines the pattern of the regular expression, and the other defines
		the flags used in the regular expression.

		Given another RegExp object, the new one copies its source and flags,
		with a `lastIndex` of 0; flags may not be given with it.

		When `flags` is null, a pattern that holds a second `/` not preceded
		by a backslash takes the characters after it as flags, and keeps the
		whole text as its source, as Flash Player does: `new RegExp("/a/g")`
		is global and matches the text `/a/g`.

		@param	pattern	The pattern of the regular expression (also known as
		the constructor string), or another RegExp object. Null is taken as
		an empty pattern, and any other value as its string.
		@param	flags	The modifiers of the pattern: `g`, `i`, `m`, `s` and
		`x`, in any order. Other characters are ignored.
		@throws	TypeError	Error #1100 when `pattern` is a RegExp object and
		`flags` is not null.
	**/
	public function new(?pattern:Dynamic, ?flags:Dynamic)
	{
		__lastIndex = 0;
		if ((pattern is RegExp))
		{
			if (flags != null)
			{
				throw new TypeError("Error #1100: Cannot supply flags when constructing one RegExp from another.", 1100);
			}
			var other:RegExp = cast pattern;
			__source = other.__source;
			__global = other.__global;
			__options = other.__options;
			__namedGroups = other.__namedGroups;
			__program = other.__program;
			return;
		}
		__source = pattern == null ? "" : Std.string(pattern);
		var text:String = flags == null ? null : Std.string(flags);
		var flagStart = 0;
		var slashes = 0;
		__namedGroups = false;
		var length = __source.length;
		for (i in 0...length)
		{
			var c = StringTools.fastCodeAt(__source, i);
			// Flash Player's scan stops at a NUL
			if (c == 0) break;
			if (c == "(".code && i + 3 < length && __source.substr(i + 1, 3) == "?P<")
			{
				__namedGroups = true;
			}
			else if (text == null && c == "/".code && (i == 0 || StringTools.fastCodeAt(__source, i - 1) != "\\".code) && slashes++ > 0)
			{
				text = __source;
				flagStart = i + 1;
			}
		}
		__global = false;
		__options = 0;
		if (text != null)
		{
			for (i in flagStart...text.length)
			{
				switch (StringTools.fastCodeAt(text, i))
				{
					case "g".code:
						__global = true;
					case "i".code:
						__options |= RegExpCompiler.CASELESS;
					case "m".code:
						__options |= RegExpCompiler.MULTILINE;
					case "s".code:
						__options |= RegExpCompiler.DOTALL;
					case "x".code:
						__options |= RegExpCompiler.EXTENDED;
					default:
				}
			}
		}
		__program = __compile(__source, __options);
	}

	/**
		Performs a search for the regular expression on the given string.

		If the `g` (global) flag is not set, the search starts at the
		beginning of the string and ignores `lastIndex`. If it is set, the
		search starts at `lastIndex`, and `lastIndex` is set to the position
		after the match, or to 0 when there is none.

		@param	s	The string to search. Null is taken as an empty string.
		@return	Null when there is no match; otherwise the match, with the
		substring each parenthetical group matched, its `index` and the
		`input` string.
	**/
	public function exec(s:String = ""):RegExpMatch
	{
		if (s == null) s = "";
		var subject = __subjectOf(s);
		if (!__search(subject, __global ? __lastIndex : 0))
		{
			if (__global) __lastIndex = 0;
			return null;
		}
		if (__global) __lastIndex = __program.captures[1];
		return __result(subject);
	}

	/**
		Tests for a match of the regular expression in the given string, with
		the same rules for `lastIndex` as `exec()`.

		@param	s	The string to test. Null is taken as an empty string.
		@return	Whether there is a match.
	**/
	public function test(s:String = ""):Bool
	{
		if (s == null) s = "";
		var found = __search(__subjectOf(s), __global ? __lastIndex : 0);
		if (__global) __lastIndex = found ? __program.captures[1] : 0;
		return found;
	}

	/**
		Returns a string of the regular expression: its source between two
		slashes, then its flags in the order `g`, `i`, `m`, `s`, `x`.
	**/
	public function toString():String
	{
		var out = "/" + __source + "/";
		if (__global) out += "g";
		if (__options & RegExpCompiler.CASELESS != 0) out += "i";
		if (__options & RegExpCompiler.MULTILINE != 0) out += "m";
		if (__options & RegExpCompiler.DOTALL != 0) out += "s";
		if (__options & RegExpCompiler.EXTENDED != 0) out += "x";
		return out;
	}

	/**
		ActionScript 3.0's `String.match()` with this regular expression.

		Without the `g` flag it is `exec()` from the start of the string, and
		`lastIndex` is neither used nor changed. With it, the result is never
		null: `groups` holds every match, `index` is -1 and `input` null, since
		Flash Player's Array has neither; the search stops at the first empty
		match, which it leaves out, and `lastIndex` is left as Flash Player
		leaves it.

		Serves compiled ActionScript 3.0 code.
	**/
	@:noCompletion public function match(subject:String):RegExpMatch
	{
		if (subject == null) subject = "";
		var text = __subjectOf(subject);
		if (!__global)
		{
			return __search(text, 0) ? __result(text) : null;
		}
		var previous = __lastIndex;
		__lastIndex = 0;
		var matches = [];
		while (true)
		{
			var last = __lastIndex;
			var found = __search(text, __lastIndex);
			__lastIndex = found ? __program.captures[1] : 0;
			if (!found || last == __lastIndex) break;
			matches.push(text.substring(__program.captures[0], __program.captures[1]));
		}
		if (__lastIndex == previous) __lastIndex++;
		return new RegExpMatch(matches, -1, null, [], []);
	}

	/**
		ActionScript 3.0's `String.replace()` with this regular expression and
		a replacement string, which may hold `$&` (the match), `` $` `` (what
		comes before it), `$'` (what comes after it), `$n` and `$nn` (a
		group) and `$$` (a dollar sign). Without the `g` flag only the first
		match is replaced. `lastIndex` is neither used nor changed.

		Serves compiled ActionScript 3.0 code.
	**/
	@:noCompletion public function replace(subject:String, replacement:String):String
	{
		if (subject == null) subject = "";
		if (replacement == null) replacement = "null";
		var text = __subjectOf(subject);
		var length = text.length;
		var buffer = new StringBuf();
		var last = 0;
		var groups = __program == null ? 0 : __program.groupCount;
		while (last <= length && __program != null && __program.exec(text, last))
		{
			var captures = __program.captures;
			var start = captures[0];
			var end = captures[1];
			buffer.add(text.substring(last, start));
			// The text between the $ patterns is copied in runs
			var i = 0;
			var run = 0;
			var count = replacement.length;
			while (i < count)
			{
				if (StringTools.fastCodeAt(replacement, i) != "$".code || i + 1 >= count)
				{
					i++;
					continue;
				}
				var next = StringTools.fastCodeAt(replacement, i + 1);
				var insert:String = null;
				var skip = 2;
				if (next == "$".code)
				{
					insert = "$";
				}
				else if (next == "&".code)
				{
					insert = text.substring(start, end);
				}
				else if (next == "`".code)
				{
					insert = text.substring(0, start);
				}
				else if (next == "'".code)
				{
					// avmplus copies what follows the match as a C string, which ends at a NUL
					insert = text.substring(end, length);
					var zero = insert.indexOf(String.fromCharCode(0));
					if (zero >= 0) insert = insert.substr(0, zero);
				}
				else if (next >= "0".code && next <= "9".code)
				{
					var group = next - "0".code;
					var after = i + 2 < count ? StringTools.fastCodeAt(replacement, i + 2) : -1;
					if (after >= "0".code && after <= "9".code)
					{
						// Two digits name a group only when there are that many; Flash Player then moves on by two characters only from 10
						var two = group * 10 + after - "0".code;
						if (two <= groups) group = two;
					}
					if (group >= 1 && group <= groups)
					{
						insert = captures[2 * group] >= 0 ? text.substring(captures[2 * group], captures[2 * group + 1]) : "";
						if (group >= 10) skip = 3;
					}
				}
				if (insert == null)
				{
					i++;
					continue;
				}
				buffer.addSub(replacement, run, i - run);
				buffer.add(insert);
				i += skip;
				run = i;
			}
			buffer.addSub(replacement, run, count - run);
			last = __advance(text, buffer, start, end);
			if (!__global) break;
		}
		if (last < length) buffer.add(text.substring(last, length));
		return buffer.toString();
	}

	/**
		ActionScript 3.0's `String.replace()` with this regular expression and
		a replacement function. For each match, `replacer` is given the
		arguments Flash Player gives the function, in one Array: the match,
		the substring each group matched (an empty string for a group that
		took no part), the position of the match counted in UTF-8 bytes, as
		Flash Player counts it there, and the subject. It returns the text to
		put in the match's place. Without the `g` flag only the first match is
		replaced; with it, the search stops before the end of the string, as
		Flash Player's does. `lastIndex` is neither used nor changed.

		Serves compiled ActionScript 3.0 code.
	**/
	@:noCompletion public function replaceFunction(subject:String, replacer:Array<Dynamic>->String):String
	{
		if (subject == null) subject = "";
		var text = __subjectOf(subject);
		var length = text.length;
		var buffer = new StringBuf();
		var last = 0;
		var program = __program;
		while (last < length && program != null && program.exec(text, last))
		{
			var captures = program.captures;
			var start = captures[0];
			var end = captures[1];
			buffer.add(text.substring(last, start));
			var arguments:Array<Dynamic> = [text.substring(start, end)];
			for (group in 1...program.groupCount + 1)
			{
				arguments.push(captures[2 * group] >= 0 ? text.substring(captures[2 * group], captures[2 * group + 1]) : "");
			}
			arguments.push(text.utf8Offset(start));
			arguments.push(subject);
			// The replacer may run this regular expression again, which replaces the subject it keeps
			buffer.add(replacer(arguments));
			last = __advance(text, buffer, start, end);
			if (!__global) break;
		}
		if (last < length) buffer.add(text.substring(last, length));
		return buffer.toString();
	}

	/**
		ActionScript 3.0's `String.search()` with this regular expression: the
		position of the first match from the start of the string, counted in
		Unicode characters, or -1. The `g` flag and `lastIndex` play no part.

		Serves compiled ActionScript 3.0 code.
	**/
	@:noCompletion public function search(subject:String):Int
	{
		if (subject == null) subject = "";
		return __search(__subjectOf(subject), 0) ? __program.captures[0] : -1;
	}

	/**
		ActionScript 3.0's `String.split()` with this regular expression as
		the delimiter. The substrings each group matched are put between the
		parts, null for a group that took no part (`undefined`), and count
		toward `limit`. A match of no characters ends the split, unless the
		source is empty, which splits between every character. The `g` flag
		and `lastIndex` play no part.

		@param	limit	The most parts to give, as ActionScript 3.0's uint: 0
		gives an empty Array. An empty subject gives the subject alone.

		Serves compiled ActionScript 3.0 code.
	**/
	@:noCompletion public function split(subject:String, limit:UInt = 0xFFFFFFFF):Array<String>
	{
		var out:Array<String> = [];
		if (limit == 0) return out;
		if (subject == null) subject = "";
		if (subject.length == 0)
		{
			out.push(subject);
			return out;
		}
		var text = __subjectOf(subject);
		var length = text.length;
		var start = 0;
		var count:UInt = 0;
		var empty = __source.length == 0;
		while (__search(text, start))
		{
			var captures = __program.captures;
			var at = captures[0];
			var size = captures[1] - at;
			if (size == 0)
			{
				// An empty match takes one character, and ends the split unless the source is empty
				at = start + 1;
				if (!empty) break;
			}
			if (at + size > length)
			{
				start = at + size;
				break;
			}
			out.push(text.substring(start, at));
			count++;
			if (count >= limit) break;
			for (group in 1...__program.groupCount + 1)
			{
				out.push(captures[2 * group] >= 0 ? text.substring(captures[2 * group], captures[2 * group + 1]) : null);
				count++;
				// Flash Player leaves only this loop here, so the next match still adds a part
				if (count >= limit) break;
			}
			start = at + size;
		}
		if (count < limit && start <= length) out.push(text.substring(start, length));
		return out;
	}

	@:noCompletion private static function __compile(source:String, options:Int):RegExpProgram
	{
		var key = options + "/" + source;
		var program = __cache.get(key);
		if (program == null && !__cache.exists(key))
		{
			program = RegExpCompiler.compile(source, options);
			if (__cacheSize >= 64)
			{
				__cache = new Map();
				__cacheSize = 0;
			}
			__cache.set(key, program);
			__cacheSize++;
		}
		return program;
	}

	/**
		After a match from `start` to `end`: the position to search from
		next. An empty match of a global regular expression copies one
		character to the result and moves past it, so the search moves on.
	**/
	@:noCompletion private function __advance(text:RegExpSubject, buffer:StringBuf, start:Int, end:Int):Int
	{
		if (end == start && __global)
		{
			if (end < text.length) buffer.add(text.substring(end, end + 1));
			return end + 1;
		}
		return end;
	}

	@:noCompletion private function __result(subject:RegExpSubject):RegExpMatch
	{
		var program = __program;
		var captures = program.captures;
		var groups = [];
		for (group in 0...program.groupCount + 1)
		{
			groups.push(captures[2 * group] >= 0 ? subject.substring(captures[2 * group], captures[2 * group + 1]) : null);
		}
		var names = [];
		var values = [];
		if (__namedGroups)
		{
			for (i in 0...program.names.length)
			{
				var group = program.nameGroups[i];
				names.push(program.names[i]);
				values.push(captures[2 * group] >= 0 ? subject.substring(captures[2 * group], captures[2 * group + 1]) : "");
			}
		}
		return new RegExpMatch(groups, captures[0], subject.text, names, values);
	}

	/**
		Looks for a match from code point `start`, as avmplus's exec does:
		with a group named by `(?P<` above number 48, a match counts as none.
	**/
	@:noCompletion private function __search(subject:RegExpSubject, start:Int):Bool
	{
		var program = __program;
		if (program == null || !program.exec(subject, start)) return false;
		if (__namedGroups)
		{
			for (group in program.nameGroups)
			{
				if (group > 48)
				{
					program.captures = null;
					return false;
				}
			}
		}
		return true;
	}

	@:noCompletion private function __subjectOf(text:String):RegExpSubject
	{
		if (__subject == null || __subject.text != text)
		{
			__subject = new RegExpSubject(text);
		}
		return __subject;
	}

	// Getters & Setters
	@:noCompletion private function get_dotall():Bool
	{
		return __options & RegExpCompiler.DOTALL != 0;
	}

	@:noCompletion private function get_extended():Bool
	{
		return __options & RegExpCompiler.EXTENDED != 0;
	}

	@:noCompletion private function get_global():Bool
	{
		return __global;
	}

	@:noCompletion private function get_ignoreCase():Bool
	{
		return __options & RegExpCompiler.CASELESS != 0;
	}

	@:noCompletion private function get_lastIndex():Int
	{
		return __lastIndex;
	}

	@:noCompletion private function set_lastIndex(value:Int):Int
	{
		return __lastIndex = value;
	}

	@:noCompletion private function get_multiline():Bool
	{
		return __options & RegExpCompiler.MULTILINE != 0;
	}

	@:noCompletion private function get_source():String
	{
		return __source;
	}
}
#else
typedef RegExp = flash.utils.RegExp;
#end
