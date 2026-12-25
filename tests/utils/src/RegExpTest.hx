package;

import openfl.errors.TypeError;
import openfl.utils.RegExp;
#if !flash
import openfl.utils._internal.RegExpUnicode;
#end
import utest.Assert;
import utest.Test;

/**
	Tests of RegExp's constructor, properties, `exec()` and `test()`.

	The expected values are Flash Player's: the output Flash Player gave for
	Ruffle's tests regexp_constr, regexp_exec, regexp_extended,
	regexp_multiargs, regexp_test and regexp_toString (each test names its
	source), and AIR 32's answers.
**/
class RegExpTest extends Test
{
	private static inline var MOST_NESTED:Int = #if (cpp && debug) 100 #else 500 #end;

	// Ruffle's regexp_constr: Flash Player's output

	public function test_constructorEmpty()
	{
		var re = new RegExp();
		Assert.equals("//", re.toString());
		Assert.equals("", re.source);
		Assert.isFalse(re.dotall);
		Assert.isFalse(re.extended);
		Assert.isFalse(re.global);
		Assert.isFalse(re.ignoreCase);
		Assert.isFalse(re.multiline);
	}

	public function test_constructorFlags()
	{
		checkFlags("empty flags", "", "/empty flags/", false, false, false, false, false);
		checkFlags("dotall flag", "s", "/dotall flag/s", true, false, false, false, false);
		checkFlags("extended flag", "x", "/extended flag/x", false, true, false, false, false);
		checkFlags("global flag", "g", "/global flag/g", false, false, true, false, false);
		checkFlags("ignoreCase flag", "i", "/ignoreCase flag/i", false, false, false, true, false);
		checkFlags("multiline flag", "m", "/multiline flag/m", false, false, false, false, true);
		checkFlags("all flags", "sxgim", "/all flags/gimsx", true, true, true, true, true);
		checkFlags("invalid flags", "|%?-/.\u3042a", "/invalid flags/", false, false, false, false, false);
		checkFlags("uppercase flags", "SXGIM", "/uppercase flags/", false, false, false, false, false);
		checkFlags("duplicate flags", "ssgg", "/duplicate flags/gs", true, false, true, false, false);
	}

	public function test_constructorFromRegExp()
	{
		var source = new RegExp("#((.*))$", "m");
		var copy = new RegExp(source);
		Assert.equals("/#((.*))$/m", copy.toString());
		Assert.isTrue(copy.multiline);
		Assert.isFalse(copy.global);

		var dotall = new RegExp(new RegExp("dotall embedded flags", "s"));
		Assert.equals("/dotall embedded flags/s", dotall.toString());
		Assert.isTrue(dotall.dotall);

		// TypeError #1100, with Flash Player's message
		for (flags in ["", "s"])
		{
			var error:TypeError = null;
			try
			{
				new RegExp(new RegExp("separate flags", "s"), flags);
			}
			catch (e:TypeError)
			{
				error = e;
			}
			Assert.notNull(error);
			if (error != null)
			{
				Assert.equals(1100, error.errorID);
				Assert.equals("Error #1100: Cannot supply flags when constructing one RegExp from another.", error.message);
			}
		}
	}

	public function test_constructorCopyKeepsNoLastIndex()
	{
		// AIR 32 gives a copy of /ab/gi a lastIndex of 0, and a new object
		var re = new RegExp("ab", "gi");
		re.lastIndex = 2;
		var copy = new RegExp(re);
		Assert.equals(0, copy.lastIndex);
		Assert.equals("/ab/gi", copy.toString());
		Assert.isFalse(copy == re);
		Assert.isTrue(copy.test("xAB"));
	}

	public function test_constructorValues()
	{
		// AIR 32: a value is taken as its string
		Assert.equals("/1.5/", new RegExp(1.5).toString());
		Assert.equals("/true/", new RegExp(true).toString());
		Assert.equals("/a/", new RegExp("a", 5).toString());
		Assert.equals("/a/gimsx", new RegExp("a", "gimsxgimsx").toString());
		Assert.equals("/a/gimsx", new RegExp("a", "xsmig").toString());
		Assert.equals("/a/g", new RegExp("a", " g").toString());
		Assert.equals("/a/g", new RegExp("a", "ygu").toString());
	}

	public function test_constructorSlashFlags()
	{
		// AIR 32: with no flags, letters after a second unescaped slash are flags, and the source keeps the whole text
		var re = new RegExp("/abc/g");
		Assert.equals("/abc/g", re.source);
		Assert.equals("//abc/g/g", re.toString());
		Assert.isTrue(re.global);
		Assert.isTrue(re.test("x/abc/g"));
		Assert.isFalse(re.test("abc"));

		Assert.equals("/a/b/gi/gi", new RegExp("a/b/gi").toString());
		Assert.equals("/abc//", new RegExp("abc/").toString());
		Assert.equals("///x/x", new RegExp("//x").toString());
		Assert.isTrue(new RegExp("//x").extended);
		Assert.equals("//abc/gG/g", new RegExp("/abc/gG").toString());
		// an escaped slash does not count
		Assert.equals("/a\\/b/g/", new RegExp("a\\/b/g").toString());
		Assert.isFalse(new RegExp("a\\/b/g").global);
		Assert.equals("/a/b\\/c/s/s", new RegExp("a/b\\/c/s").toString());
		Assert.equals("/\\/a/x/i/i", new RegExp("\\/a/x/i").toString());
		Assert.isTrue(new RegExp("\\/a/x/i").ignoreCase);
		Assert.isFalse(new RegExp("\\/a/x/i").extended);
		// AIR 32: Flash Player's scan of the source stops at a NUL
		var nul = String.fromCharCode(0);
		Assert.isFalse(new RegExp("/a" + nul + "/g").global);
		Assert.isTrue(new RegExp("/a" + nul + "/g").test("/a" + nul + "/g"));
		Assert.isTrue(new RegExp("/a/g" + nul).global);
		// AIR 32: the source, and what follows its last slash as flags
		var cases = ["a//i" => "i", "\\//i/g" => "g", "///g" => "g", "/a/xgims" => "gimsx", "a(?P<" => "", "(?P<n" => "", "//" => "", "/" => ""];
		for (source in cases.keys())
		{
			Assert.equals("/" + source + "/" + cases.get(source), new RegExp(source).toString());
		}
		// flags given, even empty, turn the rule off
		Assert.equals("//abc/g/", new RegExp("/abc/g", "").toString());
		Assert.isFalse(new RegExp("/abc/g", "").global);
	}

	public function test_sourcesAndFlagsApart()
	{
		// AIR 32: two patterns whose flags and source could be read as one another
		Assert.isTrue(new RegExp("2a", "i").test("2A"));
		Assert.isTrue(new RegExp("a", "sx").test("a"));
		Assert.isFalse(new RegExp("a", "sx").test("2A"));
	}

	// Ruffle's regexp_multiargs: Flash Player's output; ActionScript 3.0 ignores the arguments after the flags

	public function test_constructorExtraArguments()
	{
		Assert.equals("/multiar/gs", new RegExp("multiar", "gs").toString());
	}

	// Ruffle's regexp_toString: Flash Player's output

	public function test_toString()
	{
		var re = new RegExp("abc", "xsmig");
		Assert.equals("/abc/gimsx", re.toString());
		Assert.equals("/abc/gimsx", Std.string(re));
		// AIR 32: the source is not escaped
		Assert.equals("/a/b/", new RegExp("a/b", "").toString());
		Assert.equals("a/b", new RegExp("a/b", "").source);
	}

	// Ruffle's regexp_exec: Flash Player's output

	public function test_exec()
	{
		Assert.equals("", show(new RegExp("").exec("")));
		Assert.equals("null", show(new RegExp("\\d+").exec("abc")));
		Assert.equals("123", show(new RegExp("\\d+").exec("abc123")));
		Assert.equals("abc", show(new RegExp("ABC", "i").exec("abc")));
		Assert.equals("\nbar", show(new RegExp(".bar", "s").exec("foo\nbar")));
	}

	public function test_execGlobalLastIndex()
	{
		var re = new RegExp("(\\w*)sh(\\w*)", "ig");
		var subject = "She sells seashells by the seashore";
		var result:Dynamic = re.exec(subject);
		Assert.equals("She,,e", show(result));
		Assert.equals(subject, result.input);
		Assert.equals(0, result.index);
		Assert.equals(3, re.lastIndex);
		result = re.exec(subject);
		Assert.equals("seashells,sea,ells", show(result));
		Assert.equals(subject, result.input);
		Assert.equals(10, result.index);
		Assert.equals(19, re.lastIndex);
	}

	// Ruffle's regexp_extended: Flash Player's output

	public function test_execExtendedNamedGroups()
	{
		var re = new RegExp("(?#comment) ((?P<protocol>[a-zA-Z]+: \\/\\/) (?P<host>[^:\\/]*) (:(?P<port>\\d+))?)? (?P<path>[^?]*)? ((?P<query>.*))? ", "x");
		checkUrl(re, "", ",,,,,,,,", "", "", "", "", "");
		checkUrl(re, "http://", "http://,http://,http://,,,,,,", "http://", "", "", "", "");
		checkUrl(re, "http://example.org", "http://example.org,http://example.org,http://,example.org,,,,,", "http://", "example.org", "", "", "");
		checkUrl(re, "http://example.org/abc", "http://example.org/abc,http://example.org,http://,example.org,,,/abc,,", "http://", "example.org", "",
			"/abc", "");
		checkUrl(re, "http://example.org:80/abc", "http://example.org:80/abc,http://example.org:80,http://,example.org,:80,80,/abc,,", "http://",
			"example.org", "80", "/abc", "");
		checkUrl(re, "http://example.org/abc?hey", "http://example.org/abc?hey,http://example.org,http://,example.org,,,/abc,?hey,?hey", "http://",
			"example.org", "", "/abc", "?hey");
	}

	// Ruffle's regexp_test: Flash Player's output

	public function test_test()
	{
		Assert.isTrue(new RegExp("").test(""));
		Assert.isTrue(new RegExp("").test("abc"));
		Assert.isFalse(new RegExp("\\d+").test("abc"));
		Assert.isTrue(new RegExp("\\d+").test("abc 123"));
		Assert.isFalse(new RegExp("ABC").test("abc"));
		Assert.isTrue(new RegExp("ABC", "i").test("abc"));
		Assert.isFalse(new RegExp("a.b").test("a\nb"));
		Assert.isTrue(new RegExp("a.b", "s").test("a\nb"));
		Assert.isFalse(new RegExp("^bar").test("foo\nbar"));
		Assert.isTrue(new RegExp("^bar", "m").test("foo\nbar"));

		var re = new RegExp("[0-9]{3}", "g");
		Assert.equals(0, re.lastIndex);
		Assert.isTrue(re.test("0123456789"));
		Assert.equals(3, re.lastIndex);
	}

	// lastIndex, from AIR 32

	public function test_lastIndexRules()
	{
		// AIR 32 gives, for /a/g on "aXa" from each lastIndex: the match and the lastIndex after
		var expected = [-1 => "null 0", 0 => "a@0 1", 1 => "a@2 3", 2 => "a@2 3", 3 => "null 0", 4 => "null 0", 100 => "null 0"];
		for (start in [-1, 0, 1, 2, 3, 4, 100])
		{
			var re = new RegExp("a", "g");
			re.lastIndex = start;
			var result:Dynamic = re.exec("aXa");
			var got = (result == null ? "null" : show(result) + "@" + result.index) + " " + re.lastIndex;
			Assert.equals(expected.get(start), got, "lastIndex " + start);
		}

		// an empty match at the end, from lastIndex equal to the length
		var empty = new RegExp("x*", "g");
		empty.lastIndex = 3;
		var result:Dynamic = empty.exec("abc");
		Assert.equals(3, result.index);
		Assert.equals(3, empty.lastIndex);
		// an empty match does not move lastIndex
		empty.lastIndex = 1;
		result = empty.exec("abc");
		Assert.equals(1, result.index);
		Assert.equals(1, empty.lastIndex);

		// not global: lastIndex is neither used nor changed
		var plain = new RegExp("a");
		plain.lastIndex = 2;
		result = plain.exec("aXa");
		Assert.equals(0, result.index);
		Assert.equals(2, plain.lastIndex);
		Assert.isTrue(plain.test("aXa"));
		Assert.equals(2, plain.lastIndex);
		// AIR 32: even where there is no match, or none after it
		Assert.isNull(plain.exec("bbb"));
		Assert.equals(2, plain.lastIndex);
		Assert.isFalse(plain.test("bbb"));
		Assert.equals(2, plain.lastIndex);
		Assert.isTrue(plain.test("abb"));
		Assert.equals(0, plain.exec("abb").index);

		// test() moves lastIndex as exec() does
		var re = new RegExp("a", "g");
		Assert.isTrue(re.test("aXa"));
		Assert.equals(1, re.lastIndex);
		Assert.isTrue(re.test("aXa"));
		Assert.equals(3, re.lastIndex);
		Assert.isFalse(re.test("aXa"));
		Assert.equals(0, re.lastIndex);

		// a negative lastIndex is kept as set
		re.lastIndex = -3;
		Assert.equals(-3, re.lastIndex);
	}

	public function test_execArguments()
	{
		// AIR 32: exec() with no argument searches an empty string
		Assert.equals("", show(new RegExp("^$").exec()));
		Assert.isTrue(new RegExp("^$").test());
	}

	// Positions count code points, as Flash Player's do

	public function test_indexesCountCodePoints()
	{
		#if flash
		if (AirVersion.isAnother()) return;
		#end
		var emoji = "\u{1F600}";
		// AIR 32 gives index 1 and lastIndex 2 after the emoji
		var result:Dynamic = new RegExp("a").exec(emoji + "a");
		Assert.equals(1, result.index);
		var re = new RegExp("a", "g");
		re.exec(emoji + "ab");
		Assert.equals(2, re.lastIndex);
		re.lastIndex = 1;
		result = re.exec(emoji + "a");
		Assert.equals(1, result.index);
		Assert.equals(2, re.lastIndex);
		re.lastIndex = 2;
		Assert.isNull(re.exec(emoji + "ab"));
		re.lastIndex = 2;
		Assert.isNull(re.exec("\u00e9ab"));
		Assert.equals(0, re.lastIndex);
		// the dot takes the whole character
		Assert.equals(emoji, show(new RegExp("^.$").exec(emoji)));
		Assert.equals(emoji, show(new RegExp("[^a]").exec(emoji)));
		Assert.equals(emoji, show(new RegExp(emoji).exec("x" + emoji)));
	}

	#if !hl // whose strings hold none
	public function test_loneSurrogates()
	{
		// Only targets with UTF-16 strings can hold a lone surrogate
		if ("\u{1F600}".length != 2)
		{
			Assert.pass();
			return;
		}
		var lone = String.fromCharCode(0xD800);
		// AIR 32: a lone surrogate reads as U+FFFD, in the subject and in the pattern
		Assert.equals("\u{FFFD}", show(new RegExp(".").exec(lone)));
		Assert.equals("\u{FFFD}", show(new RegExp(".").exec(String.fromCharCode(0xDC00) + "a")));
		Assert.equals("\u{FFFD}", show(new RegExp("\\uFFFD").exec(lone)));
		Assert.equals("\u{FFFD}", show(new RegExp(lone).exec("\u{FFFD}")));
		var result:Dynamic = new RegExp("a").exec(lone + "a");
		Assert.equals(1, result.index);
		Assert.equals(lone + "a", result.input);
		// \uD83D names a surrogate: PCRE2 refuses it
		Assert.isNull(new RegExp("\\uD83D").exec(lone));
	}
	#end

	// Named groups, from AIR 32

	#if !flash
	public function test_namedGroups()
	{
		var result = new RegExp("(?P<n>a)|(?P<m>b)").exec("b");
		Assert.equals("b,,b", result.toString());
		Assert.isNull(result.groups[1]);
		Assert.equals("b", result.groups[2]);
		Assert.equals(3, result.length);
		// in name order, an unset group as an empty string
		Assert.equals("m,n", result.names.join(","));
		Assert.equals("b,", result.namedValues.join(","));
		Assert.equals("", result.named("n"));
		Assert.equals("b", result.named("m"));
		Assert.isNull(result.named("x"));

		// only (?P< makes properties, as in Flash Player
		result = new RegExp("(?<n>a)|(?<m>b)").exec("b");
		Assert.equals(0, result.names.length);
		result = new RegExp("(?P<n>a)(?<m>b)").exec("ab");
		Assert.equals("m,n", result.names.join(","));
		Assert.equals("b,a", result.namedValues.join(","));

		// a later entry of a name replaces an earlier one
		result = new RegExp("(?J)(?P<n>a)|(?P<n>b)").exec("b");
		Assert.equals("n,n", result.names.join(","));
		Assert.equals(",b", result.namedValues.join(","));
		Assert.equals("b", result.named("n"));
		result = new RegExp("(?J)(?P<n>a)|(?P<n>b)").exec("a");
		Assert.equals("", result.named("n"));

		result = new RegExp("(?P<zz>a)(?P<aa>b)").exec("ab");
		Assert.equals("aa,zz", result.names.join(","));
		Assert.equals("b,a", result.namedValues.join(","));

		// AIR 32: (?P< after a NUL is not seen
		var nul = String.fromCharCode(0);
		Assert.equals(0, new RegExp(nul + "(?P<n>a)").exec(nul + "a").names.length);
		Assert.equals("n", new RegExp("(?P<n>a)" + nul).exec("a" + nul).names.join(","));
	}
	#end

	public function test_namedGroupAbove48()
	{
		// AIR 32: a named group numbered above 48 makes exec() find nothing; 48 and below are fine
		var forty = "";
		for (i in 0...40)
		{
			forty += "(a)";
		}
		var subject = "";
		for (i in 0...60)
		{
			subject += "a";
		}
		var result:Dynamic = new RegExp(forty + "(?P<late>a)").exec(subject);
		Assert.notNull(result);
		Assert.equals(42, result.length);
		var fifty = forty + "(a)(a)(a)(a)(a)(a)(a)(a)(a)(a)";
		Assert.isNull(new RegExp(fifty + "(?P<late>a)").exec(subject));
		var exactly = forty + "(a)(a)(a)(a)(a)(a)(a)";
		Assert.notNull(new RegExp(exactly + "(?P<late>a)").exec(subject));
		Assert.isNull(new RegExp(exactly + "(a)(?P<late>a)").exec(subject));
		var re = new RegExp(fifty + "(?P<late>a)", "g");
		re.lastIndex = 3;
		Assert.isFalse(re.test(subject));
		Assert.equals(0, re.lastIndex);
		// without (?P<, group 51 is fine
		Assert.notNull(new RegExp(fifty + "(?<late>a)").exec(subject));
	}

	public function test_groupCount()
	{
		// AIR 32: no limit of 32 groups
		var source = "";
		var subject = "";
		for (i in 0...60)
		{
			source += "(a)";
			subject += "a";
		}
		var result:Dynamic = new RegExp(source).exec(subject);
		Assert.equals(61, result.length);
		result = new RegExp(source + "|(b)").exec("b");
		Assert.equals(62, result.length);
		Assert.equals("b", group(result, 61));
		Assert.isNull(group(result, 60));
	}

	// Invalid patterns, from AIR 32

	public function test_invalidPatterns()
	{
		for (source in ["(", ")", "[", "a{2,1}", "*a", "a**", "\\", "(?<n", "(?P<n>a)(?P<n>b)", "(?<=a+)b", "[z-a]", "x{65536}", "(?z)", "\\k<zz>",
			"(a)\\2", "(?(1)a|b)", "\\c", "(?#x", "(?i", "a{2}{3}", "\\l", "\\L", "\\o", "[a-\\d]", "(?<=a(?:b|cd))", "\\8", "(a)\\g{+1}(b)",
			"[:alpha:]", "\\N{U+41}", "(?P<0>a)", "\\uD83D", "(*FOO)a"])
		{
			// PCRE2 refuses it: no throw, and nothing is ever found
			var re = new RegExp(source, "g");
			Assert.equals(source, re.source);
			Assert.equals("/" + source + "/g", re.toString());
			Assert.isTrue(re.global);
			re.lastIndex = 2;
			Assert.isNull(re.exec("((a[b\\c)a*a{2,1}"), source);
			Assert.equals(0, re.lastIndex);
			re.lastIndex = 2;
			Assert.isFalse(re.test("a"));
			Assert.equals(0, re.lastIndex);
			Assert.isFalse(new RegExp(re).test(""));
		}
	}

	// Flash Player's PCRE2 rules, from AIR 32

	public function test_unicodeClasses()
	{
		// \d, \w, \s and \b follow Unicode properties
		Assert.equals("\u0660\u0661\u0662", show(new RegExp("\\d+").exec("x\u0660\u0661\u0662y")));
		Assert.equals("\u00e9t\u00e9", show(new RegExp("\\w+").exec("-\u00e9t\u00e9 \u4e00")));
		Assert.equals("\u00a0\u3000\u2003", show(new RegExp("\\s+").exec("a\u00a0\u3000\u2003b")));
		Assert.isNull(new RegExp("\\s").exec("\u200b\u2060\ufeff"));
		Assert.equals("word", show(new RegExp("\\bword\\b").exec("\u00e9word words word")));
		Assert.equals(12, new RegExp("\\bword\\b").exec("\u00e9word words word").index);
		Assert.equals("\u00e9", show(new RegExp("\\w").exec("!\u00e9")));
		Assert.equals("\u{1D400}\u{1D401}", show(new RegExp("\\w+").exec("\u{1D400}\u{1D401}!")));
	}

	public function test_unicodeProperties()
	{
		// AIR 32: the first and last code points of every category and script, and those next to them
		var wrong:Array<String> = [];
		for (property in RegExpUnicodeCases.properties)
		{
			var parts = property.split(" ");
			var name = parts[0];
			var first = Std.parseInt("0x" + parts[1]);
			var last = Std.parseInt("0x" + parts[2]);
			var is = new RegExp("^\\p{" + name + "}$");
			var not = new RegExp("^\\P{" + name + "}$");
			for (c in [first, last])
			{
				var text = RegExpCorpusTest.codePoint(c);
				if (!is.test(text) || not.test(text)) wrong.push(name + " " + StringTools.hex(c));
			}
			for (c in [first - 1, last + 1])
			{
				// NUL and the surrogates are not among the cases
				if (c < 1 || c > 0x10FFFF || (c >= 0xD800 && c <= 0xDFFF)) continue;
				var text = RegExpCorpusTest.codePoint(c);
				if (is.test(text) || !not.test(text)) wrong.push(name + " not " + StringTools.hex(c));
			}
		}
		Assert.equals("", wrong.join(", "));
		// AIR 32: scripts of later Unicode versions make the pattern invalid
		for (name in RegExpUnicodeCases.refused)
		{
			Assert.isFalse(new RegExp("a|\\p{" + name + "}").test("a"), name);
		}
		// AIR 32: \p{Cs} is valid, and nothing has it, since a lone surrogate reads as U+FFFD
		Assert.isTrue(new RegExp("a|\\p{Cs}").test("a"));
		Assert.isTrue(new RegExp("^\\P{Cs}$").test("a"));
		Assert.isFalse(new RegExp("\\p{Cs}").test("a\u{FFFD}\u{1F600}"));
	}

	#if !flash
	public function test_unicodeTables()
	{
		// AIR 32: every code point of every category and script, as a checksum each
		var categories = [for (name in RegExpUnicode.categoryNames) 0];
		var scripts = [for (name in RegExpUnicode.scriptNames) 0];
		for (span in [[1, 0xD7FF], [0xE000, 0x2FFFF], [0xE0000, 0xE0FFF]])
		{
			for (c in span[0]...span[1] + 1)
			{
				var category = RegExpUnicode.category(c);
				categories[category] = (categories[category] * 31 + c) % 1000003;
				var script = RegExpUnicode.script(c);
				scripts[script] = (scripts[script] * 31 + c) % 1000003;
			}
		}
		var wrong:Array<String> = [];
		for (property in RegExpUnicodeCases.properties)
		{
			var parts = property.split(" ");
			var i = RegExpUnicode.categoryNames.indexOf(parts[0]);
			var sum = i >= 0 ? categories[i] : scripts[RegExpUnicode.scriptNames.indexOf(parts[0])];
			if (sum != Std.parseInt("0x" + parts[3])) wrong.push(parts[0]);
		}
		Assert.equals("", wrong.join(", "));
	}
	#end

	public function test_caseSets()
	{
		// AIR 32: every character that matches another with the i flag
		var wrong:Array<String> = [];
		for (row in RegExpUnicodeCases.caseSets)
		{
			for (set in row.split(" "))
			{
				var members = [for (member in set.split(",")) RegExpCorpusTest.codePoint(Std.parseInt("0x" + member))];
				var all = members.join("");
				for (member in members)
				{
					var found = new RegExp("(?:" + member + ")*", "i").exec(all);
					if (show(found) != all || new RegExp("[^" + member + "]", "i").test(all)) wrong.push(set);
				}
			}
		}
		Assert.equals("", wrong.join(", "));
	}

	public function test_caseFolding()
	{
		// i follows Unicode's simple case folding, but not the Turkish i
		Assert.isTrue(new RegExp("caf\u00c9", "i").test("CAF\u00e9"));
		Assert.isTrue(new RegExp("k", "i").test("\u212a"));
		Assert.isTrue(new RegExp("\u212a", "i").test("k"));
		Assert.isTrue(new RegExp("s", "i").test("\u017f"));
		Assert.equals("\u03c3\u03c2\u03a3", show(new RegExp("\u03a3+", "i").exec("\u03c3\u03c2\u03a3")));
		Assert.isTrue(new RegExp("\u00df", "i").test("\u1e9e"));
		Assert.isFalse(new RegExp("ss", "i").test("\u00df"));
		Assert.equals("I", show(new RegExp("i", "i").exec("\u0130\u0131I")));
		Assert.equals("AZ\u212a\u017f", show(new RegExp("[a-z]+", "i").exec("AZ\u212a\u017f")));
		Assert.isTrue(new RegExp("(\u00e9)\\1", "i").test("\u00e9\u00c9"));
		Assert.isFalse(new RegExp("[^\u00e9]", "i").test("\u00c9"));
	}

	public function test_newlines()
	{
		// newline is ANY: $ before a final newline of any kind, and . stops at each
		for (newline in ["\n", "\r", "\r\n", "\u0085", "\u2028", "\u2029", "\u000b", "\u000c"])
		{
			Assert.isTrue(new RegExp("a$").test("a" + newline));
			Assert.isFalse(new RegExp("a$").test("a" + newline + newline));
			Assert.isTrue(new RegExp("^b", "m").test("a" + newline + "b"));
			Assert.isTrue(new RegExp("a$", "m").test("a" + newline + "b"));
			Assert.isTrue(new RegExp("a\\Z").test("a" + newline));
			Assert.isFalse(new RegExp("a\\z").test("a" + newline));
			Assert.isFalse(new RegExp("a.b").test("a" + newline + "b"));
		}
	}

	public function test_extended()
	{
		// x: white space and comments go, but not in a class, after a backslash or past the end of a line
		Assert.equals("ab", show(new RegExp("a b", "x").exec("ab")));
		Assert.equals("ab", show(new RegExp("a#c\nb", "x").exec("ab")));
		Assert.equals("ab", show(new RegExp("a#c\u2028b", "x").exec("ab")));
		Assert.equals("a b", show(new RegExp("a\\ b", "x").exec("a b")));
		Assert.equals(" ", show(new RegExp("[ ]", "x").exec(" ")));
		Assert.equals("a", show(new RegExp("a+ ?", "x").exec("aa")));
		Assert.isNull(new RegExp("a\u00a0b", "x").exec("ab"));
		Assert.equals("ab", show(new RegExp("(?x) a b").exec("ab")));
		Assert.equals("ab c", show(new RegExp("(?x: a )b c").exec("ab c")));
	}

	public function test_selfReferenceIsAtomic()
	{
		// AIR 32: a group that refers to itself does not give back what it matched
		Assert.isNull(new RegExp("^(a\\1?){4}$").exec("aaaaaa"));
		Assert.equals("aaaaaaaaaa,aaaa", show(new RegExp("^(a\\1?){4}$").exec("aaaaaaaaaa")));
		Assert.equals("aaaaaa,a", show(new RegExp("^(?:(a)\\1?){4}$").exec("aaaaaa")));
		Assert.equals("aaa,aa", show(new RegExp("^(a\\1?){2}$").exec("aaa")));
	}

	public function test_verbs()
	{
		// AIR 32: (*COMMIT) after PCRE2's start at the first character
		Assert.equals(1, new RegExp("(*COMMIT)a").exec("ba").index);
		Assert.isNull(new RegExp("(*NO_START_OPT)(*COMMIT)a").exec("ba"));
		Assert.isNull(new RegExp("(*COMMIT)x?a").exec("ba"));
		Assert.isNull(new RegExp("a(*COMMIT)b").exec("acab"));
		Assert.equals("ac", show(new RegExp("a(*THEN)b|ac").exec("ac")));
		Assert.isNull(new RegExp("(a(*THEN)b)?ac").exec("ac"));
		Assert.equals(5, new RegExp("a+(*SKIP)b").exec("aaac aab").index);
		Assert.isNull(new RegExp("a(*FAIL)|c").exec("ab"));
		Assert.equals("a", show(new RegExp("a(*ACCEPT)b").exec("ac")));
	}

	// Helpers

	// Whether a pattern of `count` levels, each between `open` and `close`, matches
	private function nested(count:Int, open:String, middle:String, close:String, subject:String, before:String = "", after:String = ""):Bool
	{
		var source = new StringBuf();
		source.add(before);
		for (i in 0...count)
			source.add(open);
		source.add(middle);
		for (i in 0...count)
			source.add(close);
		source.add(after);
		return new RegExp(source.toString()).exec(subject) != null;
	}

	/**
		AIR takes these at once. A compiler that looks at a level twice for
		each time it looks at the one around it never ends.
	**/
	public function test_nestedGroups()
	{
		for (count in [1, 2, 25, MOST_NESTED - 1])
		{
			Assert.isTrue(nested(count, "(", "hello", ")", "hello"));
			Assert.isTrue(nested(count, "(?:", "a", "|b)", "xb"));
			Assert.isTrue(nested(count, "(?:b|", "a", ")", "xb"));
			Assert.isTrue(nested(count, "(?:", "a", ")?", "a"));
			Assert.isTrue(nested(count, "(?:", "a", ")*", "a"));
			Assert.isTrue(nested(count, "(?:", "a", ")++", "a"));
			Assert.isTrue(nested(count, "(?(?=a)", "a", "|b)", "xb"));
			Assert.isTrue(nested(count, "(?:", "a", "|b)", "xbc", "(?<=", ")c"));
			Assert.isTrue(nested(count, "(?:b|", "a", ")", "xbc", "(?<=", ")c"));
			Assert.isTrue(nested(count, "(?(?=a)", "a", "|b)", "xbc", "(?<=", ")c"));
			// One length for each way through it
			Assert.isFalse(nested(count, "(?:", "a", "|bb)", "xbbc", "(?<=", ")c"));
		}
	}

	/**
		Every kind of group at once in the most levels there are, each of which
		must leave some of the native stack. AIR's own limit is higher, 512 to
		1000 by the kind of group.
	**/
	public function test_mostNestedGroups()
	{
		var kinds = [
			["(", ")"], ["(", ")?+"], ["(\\1?", ")"], ["(?:", ")"], ["(?:", ")*"], ["(?:", ")++"], ["(?:b|", ")??"], ["(?=", ")"], ["(?>", ")?+"], ["(?(?=a)", "|b)"]
		];
		for (kind in kinds)
		{
			Assert.isTrue(nested(MOST_NESTED, kind[0], "a", kind[1], "a"), kind.join("a"));
			#if flash
			Assert.isFalse(nested(1001, kind[0], "a", kind[1], "a"), kind.join("a"));
			#else
			Assert.isFalse(nested(MOST_NESTED + 1, kind[0], "a", kind[1], "a"), kind.join("a"));
			Assert.isFalse(nested(100000, kind[0], "a", kind[1], "a"), kind.join("a"));
			#end
		}
		Assert.isTrue(nested(MOST_NESTED, "(?<=", "a", ")", "ab", "", "b"));
		Assert.isTrue(nested(MOST_NESTED, "(?!", "a", ")", "a"));

		// Groups side by side are not nested
		var source = new StringBuf();
		for (i in 0...1100)
			source.add("(?:a)");
		Assert.isNull(new RegExp(source.toString()).exec("a"));
		Assert.notNull(new RegExp(source.toString() + "|a").exec("a"));
	}

	// Each group calls the one before it twice, all inside a lookbehind
	public function test_nestedCalls()
	{
		function calls(count:Int, first:String):Bool
		{
			var source = new StringBuf();
			source.add("x|(?:" + first);
			for (i in 1...count)
				source.add("((?" + i + ")(?" + i + "))");
			source.add("|y)(?<=(?" + count + ")|y)");
			return new RegExp(source.toString()).exec("x") != null;
		}
		Assert.isTrue(calls(5, "()"));
		Assert.isTrue(calls(28, "()"));
		// Twice as many characters each time, up to 65535. Before that AIR finds the whole pattern too long, at 32768.
		Assert.isTrue(calls(15, "(a)"));
		#if !flash
		Assert.isTrue(calls(16, "(a)"));
		#end
		Assert.isFalse(calls(17, "(a)"));
		Assert.isFalse(calls(33, "(a)"));
		Assert.isFalse(calls(40, "(a)"));
	}

	public function test_longLookbehind()
	{
		Assert.isTrue(new RegExp("x|(?<=a{65534}a)").test("x"));
		Assert.isFalse(new RegExp("x|(?<=a{65534}aa)").test("x"));
		Assert.isTrue(new RegExp("x|(?<=a{30000}b{30000}c{5535})").test("x"));
		Assert.isFalse(new RegExp("x|(?<=a{30000}b{30000}c{5536})").test("x"));
		Assert.isTrue(new RegExp("x|(?<=(?:a{21845}){3})").test("x"));
		Assert.isFalse(new RegExp("x|(?<=(?:a{21846}){3})").test("x"));
		Assert.isFalse(new RegExp("x|(?<=(?:aa){32768})").test("x"));
		Assert.isFalse(new RegExp("x|(?<=(?:a{65534}){65534})").test("x"));
		// As 32-bit numbers these add up to 6584
		Assert.isFalse(new RegExp("x|(?<=a{60000}(?:a{46340}){46341}(?:a{46340}){46341}a{30000})").test("x"));
	}

	// A group that calls itself has no length, and one that others call from two places has
	public function test_callsInLookbehind()
	{
		Assert.isFalse(new RegExp("x|(a(?<=(?1)))").test("x"));
		Assert.isFalse(new RegExp("x|((?2))((?1))(?<=(?1))").test("x"));
		Assert.isFalse(new RegExp("x|((?2)|a)(b(?1)?)(?<=(?2))").test("x"));
		Assert.isTrue(new RegExp("x|(a)(b)(?<=(?1)(?2)(?1))c").test("x"));
		Assert.equals(3, new RegExp("(?<=(?1)(?2)(?1))c|(a)(b)$").exec("abac").index);
		// Each lookbehind measures for itself
		Assert.equals(3, new RegExp("(?<=(?1)(?1))(?<=(?1))(?<=b(?1)a|(?1))c|(a)$").exec("baac").index);
	}

	// Only the alternatives up to the one with an (*ACCEPT) need the same length
	public function test_acceptInLookbehind()
	{
		Assert.equals(1, new RegExp("(?<=(?:a(*ACCEPT)bb|ccc))d").exec("ad cccd").index);
		Assert.isTrue(new RegExp("x|(?<=(?:c|a(*ACCEPT)bb|ccc))d").test("x"));
		Assert.isFalse(new RegExp("x|(?<=(?:c|ccc|a(*ACCEPT)bb))d").test("x"));
	}

	// Calls count for the match limit, so that a search that only makes more and more of them ends
	public function test_callsOverTheLimit()
	{
		function runs(count:Int, limit:Int):Bool
		{
			var source = new StringBuf();
			source.add("(*LIMIT_MATCH=" + limit + ")()");
			for (i in 1...count)
				source.add("((?" + i + ")(?" + i + "))");
			return new RegExp(source.toString() + "y").exec("y") != null;
		}
		Assert.isTrue(runs(5, 100));
		Assert.isFalse(runs(6, 100));
		Assert.isTrue(runs(8, 1000));
		Assert.isFalse(runs(9, 1000));
		Assert.isFalse(runs(60, 1000));

		// One for each of the ten calls. AIR counts one more for the group itself.
		var calls = "()(?1)(?1)(?1)(?1)(?1)(?1)(?1)(?1)(?1)(?1)y";
		Assert.isTrue(new RegExp("(*LIMIT_MATCH=13)" + calls).test("y"));
		#if !flash
		Assert.isTrue(new RegExp("(*LIMIT_MATCH=12)" + calls).test("y"));
		#end
		Assert.isFalse(new RegExp("(*LIMIT_MATCH=11)" + calls).test("y"));
	}

	// Both double with each level, though the first one matches nothing at all
	public function test_nestedRepeats()
	{
		for (middle in ["", "a"])
		{
			Assert.isTrue(nested(8, "(?:", middle, "){2}", "x", "x|"));
			Assert.isFalse(nested(30, "(?:", middle, "){2}", "x", "x|"));
			Assert.isFalse(nested(500, "(?:", middle, "){2}", "x", "x|"));
		}
	}

	private function checkFlags(source:String, flags:String, text:String, dotall:Bool, extended:Bool, global:Bool, ignoreCase:Bool, multiline:Bool):Void
	{
		var re = new RegExp(source, flags);
		Assert.equals(text, re.toString());
		Assert.equals(source, re.source);
		Assert.equals(dotall, re.dotall);
		Assert.equals(extended, re.extended);
		Assert.equals(global, re.global);
		Assert.equals(ignoreCase, re.ignoreCase);
		Assert.equals(multiline, re.multiline);
	}

	private function checkUrl(re:RegExp, url:String, groups:String, protocol:String, host:String, port:String, path:String, query:String):Void
	{
		var result:Dynamic = re.exec(url);
		Assert.equals(groups, show(result));
		Assert.equals(protocol, named(result, "protocol"));
		Assert.equals(host, named(result, "host"));
		Assert.equals(port, named(result, "port"));
		Assert.equals(path, named(result, "path"));
		Assert.equals(query, named(result, "query"));
	}

	/**
		A result as Flash Player's trace() writes it.
	**/
	public static function show(result:Dynamic):String
	{
		if (result == null) return "null";
		#if flash
		// Flash Player's Array, joined as its toString() joins it
		if ((result is Array)) return (result : Array<Dynamic>).join(",");
		#end
		return Std.string(result);
	}

	private static function group(result:Dynamic, index:Int):String
	{
		#if flash
		return result[index];
		#else
		return (result : openfl.utils.RegExpMatch).groups[index];
		#end
	}

	private static function named(result:Dynamic, name:String):String
	{
		#if flash
		return Reflect.field(result, name);
		#else
		return (result : openfl.utils.RegExpMatch).named(name);
		#end
	}
}
