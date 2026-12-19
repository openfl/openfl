package;

import openfl.utils.RegExp;
import utest.Assert;
import utest.Test;

/**
	Tests of what ActionScript 3.0's `String.match()`, `replace()`,
	`search()` and `split()` do with a RegExp, which RegExp's `match()`,
	`replace()`, `replaceFunction()`, `search()` and `split()` serve.

	The expected values are Flash Player's: its output for Ruffle's tests
	string_match, string_replace, string_search and string_split, and the
	answers AIR 32 (air-oracle) gave to the probes kept with the notes of this
	work. A String given where a RegExp is expected is ActionScript 3.0's
	`new RegExp(String(p), "")`, as the tests write it. On Flash the tests call
	Flash Player's own String methods.
**/
class RegExpStringTest extends Test
{
	// Ruffle's string_match: Flash Player's output

	public function test_match()
	{
		var str = "matchablematmatmat";
		Assert.equals("mat", show(match(str, new RegExp("mat", ""))));
		var re = new RegExp("MA*T|a[a-z]*e", "i");
		re.lastIndex = 3;
		for (i in 0...3)
		{
			Assert.equals("mat", show(match(str, re)));
			Assert.equals(3, re.lastIndex);
		}
		Assert.equals("mat", show(match(str, new RegExp("MA*T|a[a-z]*e", "i"))));
		Assert.equals("mat", show(match(str, new RegExp("ma*t|a[a-z]*e", ""))));
		Assert.equals("mat,able,mat,mat,mat", show(match(str, new RegExp("ma*t|a[a-z]*e", "g"))));
		Assert.equals("", show(match(str, new RegExp("notmatch", "g"))));

		var subject = "AAA";
		Assert.equals("AAA", show(match(subject, new RegExp("(((((((((((((((((((a*)(abc|b))))))))))))))))))*.)*(...)*", "g"))));
		Assert.equals("AAA", show(match(subject, new RegExp("((((((((((((((((((d|.*)))))))))))))))))*.)*(...)*", "g"))));
		Assert.equals("AAA", show(match(subject, new RegExp("((((((((((((((((((a+)*))))))))))))))))*.)*(...)*", "g"))));
		Assert.equals("AAA,A,,,,,,,,,,,,,,,,,,", show(match(subject, new RegExp("((((((((((((((((((a+)*))))))))))))))))*.)*(...)*", ""))));
		Assert.equals("AA,A,A", show(match(subject, new RegExp("(A)(A)", ""))));
		Assert.equals("AAA", show(match(subject, new RegExp("AAA", ""))));
		Assert.equals("AA", show(match(subject, new RegExp("AA", ""))));
		Assert.equals("A", show(match(subject, new RegExp("A", ""))));
		// an object converts to its string, "Ruffle Test Object"
		Assert.equals("null", show(match(str, new RegExp("Ruffle Test Object", ""))));

		var regex = new RegExp("^\\b[A-Za-z]{1,2}", "ig");
		Assert.equals("v", show(match("v1", regex)));
		Assert.equals(1, regex.lastIndex);
		Assert.equals("v", show(match("v1", regex)));
		Assert.equals(0, regex.lastIndex);
	}

	public function test_matchLastIndex()
	{
		// AIR 32 (air-oracle): what a global match leaves in lastIndex
		var re = new RegExp("a", "g");
		re.lastIndex = 5;
		Assert.equals("a,a", show(match("aXa", re)));
		Assert.equals(0, re.lastIndex);
		re.lastIndex = 0;
		Assert.equals("a,a", show(match("aXa", re)));
		Assert.equals(1, re.lastIndex);
		re.lastIndex = 0;
		Assert.equals("", show(match("XXX", re)));
		Assert.equals(1, re.lastIndex);
		re.lastIndex = 7;
		Assert.equals("", show(match("XXX", re)));
		Assert.equals(0, re.lastIndex);

		// the first empty match ends the search, and is left out
		var empty = new RegExp("a*", "g");
		Assert.equals("aa", show(match("aab", empty)));
		Assert.equals(2, empty.lastIndex);
		Assert.equals("", show(match("baa", empty)));
		Assert.equals(0, empty.lastIndex);
		// unless it is not where the search started
		var ahead = new RegExp("(?=a)", "g");
		var result:Dynamic = match("ba", ahead);
		Assert.equals(1, result.length);
		Assert.equals(1, ahead.lastIndex);

		var plain = new RegExp("a");
		plain.lastIndex = 4;
		result = match("aXa", plain);
		Assert.equals(0, result.index);
		Assert.equals("aXa", result.input);
		Assert.equals(4, plain.lastIndex);

		#if !flash
		// the global form has neither index nor input
		var all = new RegExp("a", "g").match("aXa");
		Assert.equals(-1, all.index);
		Assert.isNull(all.input);
		Assert.equals(2, all.groups.length);
		#end
	}

	// Ruffle's string_search: Flash Player's output

	public function test_search()
	{
		var str = "mtchablematmatmat";
		Assert.equals(8, search(str, new RegExp("mat", "")));
		var re = new RegExp("MA*T|a[a-z]*e", "i");
		re.lastIndex = 3;
		for (i in 0...3)
		{
			Assert.equals(0, search(str, re));
			Assert.equals(3, re.lastIndex);
		}
		Assert.equals(0, search(str, new RegExp("MA*T|a[a-z]*e", "i")));
		Assert.equals(0, search(str, new RegExp("ma*t|a[a-z]*e", "")));
		Assert.equals(0, search(str, new RegExp("ma*t|a[a-z]*e", "g")));
		Assert.equals(-1, search(str, new RegExp("notmatch", "g")));
		var subject = "AAA";
		Assert.equals(0, search(subject, new RegExp("(((((((((((((((((((a*)(abc|b))))))))))))))))))*.)*(...)*", "g")));
		Assert.equals(0, search(subject, new RegExp("((((((((((((((((((d|.*)))))))))))))))))*.)*(...)*", "g")));
		Assert.equals(0, search(subject, new RegExp("(A)(A)", "")));
		Assert.equals(0, search(subject, new RegExp("A", "")));
		Assert.equals(-1, search(str, new RegExp("Ruffle Test Object", "")));

		// AIR 32 (air-oracle): search counts code points, and leaves lastIndex
		Assert.equals(1, search("\u{1F600}a", new RegExp("a")));
		Assert.equals(1, search("éa", new RegExp("a")));
		Assert.equals(2, search("\u{1F600}\u{1F600}a", new RegExp("a")));
		var global = new RegExp("a", "g");
		global.lastIndex = 2;
		Assert.equals(0, search("aXa", global));
		Assert.equals(2, global.lastIndex);
	}

	// Ruffle's string_replace: Flash Player's output (the replacements by a String are String's own)

	public function test_replace()
	{
		Assert.equals("  x", replace("  123", new RegExp("123", "g"), "x"));
		Assert.equals("x  ", replace("123  ", new RegExp("123", "g"), "x"));
		Assert.equals("  x  ", replace("  123  ", new RegExp("123", "g"), "x"));
		Assert.equals("123x123", replace("123  123", new RegExp(" +", "g"), "x"));
		Assert.equals("x  x", replace("123  123", new RegExp("\\d+", "g"), "x"));
		Assert.equals("xx", replace("123  123", new RegExp(".*", "g"), "x"));
		// an empty pattern
		Assert.equals("xaxaxax", replace("aaa", new RegExp("", "g"), "x"));
		// lastIndex is neither used nor changed
		var regex = new RegExp("a", "g");
		regex.lastIndex = 1;
		Assert.equals("xxxx", replace("aaaa", regex, "x"));
		Assert.equals(1, regex.lastIndex);
	}

	public function test_replaceDollar()
	{
		// Ruffle's string_replace: Flash Player's output
		Assert.equals("a$kaa", replace("abaa", new RegExp("b"), "$k"));
		Assert.equals("a|b|aa", replace("abaa", new RegExp("b"), "|$&|"));
		Assert.equals("axaxfg", replace("axbfg", new RegExp("b"), "$`"));
		Assert.equals("axfgfg", replace("axbfg", new RegExp("b"), "$'"));
		Assert.equals("a<b>c", replace("abc", new RegExp("(b)"), "<$1>"));
		Assert.equals("a<$0>c", replace("abc", new RegExp("(b)"), "<$0>"));
		Assert.equals("a<$00>c", replace("abc", new RegExp("(b)"), "<$00>"));
		Assert.equals("a<b1>c", replace("abc", new RegExp("(b)"), "<$01>"));
		Assert.equals("a<$2>c", replace("abc", new RegExp("(b)"), "<$2>"));
		Assert.equals("a<$20>c", replace("abc", new RegExp("(b)"), "<$20>"));
		Assert.equals("a<b0>c", replace("abc", new RegExp("(b)"), "<$10>"));
		var r = new RegExp("(.)(.)(.)(.)(.)(.)(.)(.)(.)(.)");
		Assert.equals("<b>#bbc", replace("abbbbbbbbb#bbc", r, "<$10>"));

		// AIR 32 (air-oracle), with (a)(b)? on "xaby" and "xay", and eleven groups on "x1234567890ay"
		var cases = [
			"$0" => ["x$0y", "x$0y", "x$0y"], "$00" => ["x$00y", "x$00y", "x$00y"], "$01" => ["xa1y", "xa1y", "x11y"], "$1" => ["xay", "xay", "x1y"],
			"$10" => ["xa0y", "xa0y", "x0y"], "$11" => ["xa1y", "xa1y", "xay"], "$2" => ["xby", "xy", "x2y"], "$&" => ["xaby", "xay", "x1234567890ay"],
			"$`" => ["xxy", "xxy", "xxy"], "$'" => ["xyy", "xyy", "xyy"], "$$" => ["x$y", "x$y", "x$y"], "$" => ["x$y", "x$y", "x$y"],
			"a$" => ["xa$y", "xa$y", "xa$y"], "$<n>" => ["x$<n>y", "x$<n>y", "x$<n>y"], "${1}" => ["x${1}y", "x${1}y", "x${1}y"],
			"$99" => ["x$99y", "x$99y", "x99y"], "$012" => ["xa12y", "xa12y", "x112y"], "$1$" => ["xa$y", "xa$y", "x1$y"],
			"$$1" => ["x$1y", "x$1y", "x$1y"], "$100" => ["xa00y", "xa00y", "x00y"]
		];
		var eleven = new RegExp("(1)(2)(3)(4)(5)(6)(7)(8)(9)(0)(a)");
		for (replacement => expected in cases)
		{
			Assert.equals(expected[0], replace("xaby", new RegExp("(a)(b)?"), replacement), replacement);
			Assert.equals(expected[1], replace("xay", new RegExp("(a)(b)?"), replacement), replacement);
			Assert.equals(expected[2], replace("x1234567890ay", eleven, replacement), replacement);
		}
		// a two-digit reference below 10 moves on by two characters only, as Flash Player does
		Assert.equals("b2-a1", replace("ab", new RegExp("(a)(b)"), "$02-$01"));
		// AIR 32 (air-oracle): $' stops at a NUL, $` does not
		var nul = String.fromCharCode(0);
		Assert.equals("[]" + nul + "b", replace("a" + nul + "b", new RegExp("a"), "[$']"));
		Assert.equals("b[bc]c", replace("b" + nul + "ac", new RegExp(nul + "a"), "[$`c]"));
		Assert.equals("a[]" + nul + "c", replace("ab" + nul + "c", new RegExp("b"), "[$']"));
		Assert.equals("[a" + nul + "]b", replace("a" + nul + "b", new RegExp("a" + nul), "[$&]"));
		Assert.equals("a[" + nul + "]b", replace("a" + nul + "b", new RegExp("(" + nul + ")"), "[$1]"));
	}

	public function test_replaceFunction()
	{
		// Ruffle's string_replace: Flash Player's output
		Assert.equals("foobbbb", replaceFunction("abbbb", new RegExp("a"), function(arguments) return "foo"));
		// the runtime converts what the function gives with ActionScript 3.0's String()
		Assert.equals("2bbbb", replaceFunction("abbbb", new RegExp("a"), function(arguments) return "2"));
		Assert.equals("undefinedbbbb", replaceFunction("abbbb", new RegExp("a"), function(arguments) return "undefined"));
		// the arguments: the match, each group (an empty string when unset), the index and the subject
		Assert.equals("<<a,a,,,2,<<a>>>>", replaceFunction("<<a>>", new RegExp("(a)(b)?|(c)"), join));

		var pattern = new RegExp("simple", "g");
		Assert.equals("this is complicated, really complicated.", replaceFunction("this is simple, really simple.", pattern, function(arguments)
		{
			return replace(arguments[0], pattern, "complicated");
		}));
	}

	public function test_replaceLoops()
	{
		// AIR 32 (air-oracle): the string loop runs while lastIndex <= length, the function loop while lastIndex < length
		var dash = function(arguments:Array<Dynamic>) return "-";
		Assert.equals("-a-b-c-", replace("abc", new RegExp("x*", "g"), "-"));
		Assert.equals("-a-b-c", replaceFunction("abc", new RegExp("x*", "g"), dash));
		Assert.equals("-", replace("", new RegExp("x*", "g"), "-"));
		Assert.equals("", replaceFunction("", new RegExp("x*", "g"), dash));
		Assert.equals("abc-", replace("abc", new RegExp("$", "g"), "-"));
		Assert.equals("abc-", replaceFunction("abc", new RegExp("$", "g"), dash));
		Assert.equals("-", replace("", new RegExp("x*"), "-"));
		Assert.equals("", replaceFunction("", new RegExp("x*"), dash));
		Assert.equals("abc-", replaceFunction("abc", new RegExp("$"), dash));
		// an empty match copies a whole character
		Assert.equals("-\u{1F600}-é-", replace("\u{1F600}é", new RegExp("(?:)", "g"), "-"));
		// not global: from the start, once, lastIndex left
		var re = new RegExp("a");
		re.lastIndex = 3;
		Assert.equals("xaaa", replace("aaaa", re, "x"));
		Assert.equals(3, re.lastIndex);
	}

	public function test_replaceFunctionIndex()
	{
		// AIR 32 (air-oracle): the function gets the index counted in UTF-8 bytes
		var index = function(arguments:Array<Dynamic>) return "<" + arguments[arguments.length - 2] + ">";
		Assert.equals("é<2>", replaceFunction("éa", new RegExp("a"), index));
		Assert.equals("\u{1F600}<4>", replaceFunction("\u{1F600}a", new RegExp("a"), index));
		Assert.equals("一<3>", replaceFunction("一a", new RegExp("a"), index));
		Assert.equals("é<2>é<5>", replaceFunction("éaéa", new RegExp("a", "g"), index));
		// named groups add no argument
		var count = function(arguments:Array<Dynamic>) return arguments.length + "";
		Assert.equals("5b", replaceFunction("ab", new RegExp("(?P<x>a)(?P<y>z)?"), count));
	}

	// Ruffle's string_split: Flash Player's output (the splits by a String are String's own)

	public function test_split()
	{
		Assert.equals("a,a,c", join(split("abbabc", new RegExp("b+"))));
		Assert.equals("ccccc", join(split("ccccc", new RegExp("b"))));
		Assert.equals(",", join(split("cccc", new RegExp(".*"))));
		Assert.equals("", join(split("", new RegExp(".*"))));
		Assert.equals("ąą,ąą", join(split("ąąbąą", new RegExp("b"))));
		Assert.equals("a,bb,b,a", join(split("abba", new RegExp("(b(b))"))));
		Assert.equals("aął", join(split("aął", new RegExp("(?:)"))));
		Assert.equals("aąbcde", join(split("aąbcde", new RegExp("f*"))));
		Assert.equals("aą,aa,a", join(split("aąbaababa", new RegExp("b"), 3)));
		// Flash Player gives 6 parts for a limit of 5 here
		Assert.equals("aą,bb,b,aa,bb,a", join(split("aąbbaabbabbabbabbabba", new RegExp("(b(b))"), 5)));
	}

	public function test_splitRules()
	{
		// AIR 32 (air-oracle)
		Assert.equals(1, split("", new RegExp("x")).length);
		Assert.equals(1, split("", new RegExp("(?:)")).length);
		Assert.equals(1, split("", new RegExp("")).length);
		Assert.equals(0, split("abc", new RegExp("b"), 0).length);
		Assert.equals("a", join(split("abc", new RegExp("b"), 1)));
		Assert.equals("a,b", join(split("abc", new RegExp("(b)"), 2)));
		Assert.equals("abc", join(split("abc", new RegExp("x*"))));
		Assert.equals("a,b,c", join(split("abc", new RegExp("", "g"))));
		Assert.equals("a,b", join(split("abc", new RegExp(""), 2)));
		Assert.equals("\u{1F600},é", join(split("\u{1F600}é", new RegExp(""))));
		Assert.equals("a,1,b", join(split("a1b2c3", new RegExp("(\\d)"), 3)));
		Assert.equals("a,1,b,2,c", join(split("a1b2c3", new RegExp("(\\d)"), 4)));
		Assert.equals("a,", join(split("ab", new RegExp("b"))));
		Assert.equals("ab", join(split("ab", new RegExp("$"))));
		Assert.equals("ab", join(split("ab", new RegExp("(?=b)"))));
		Assert.equals("abab", join(split("abab", new RegExp("b|(?=a)"))));
		Assert.equals("a,b,", join(split("a,b,", new RegExp(","))));
		// an unset group is undefined
		var parts = split("abc", new RegExp("(a)|(x)"));
		Assert.equals(4, parts.length);
		Assert.equals("", parts[0]);
		Assert.equals("a", parts[1]);
		Assert.isNull(parts[2]);
		Assert.equals("bc", parts[3]);
		// the g flag and lastIndex play no part
		var re = new RegExp("b", "g");
		re.lastIndex = 2;
		Assert.equals("a,a,", join(split("abab", re)));
		Assert.equals(2, re.lastIndex);
	}

	public function test_invalidPattern()
	{
		// AIR 32 (air-oracle): an invalid pattern finds nothing
		var re = new RegExp("(", "g");
		re.lastIndex = 2;
		Assert.equals("", show(match("abc", re)));
		Assert.equals(0, re.lastIndex);
		Assert.equals("aab", replace("aab", re, "-"));
		Assert.equals("abc", replaceFunction("abc", re, function(arguments) return "X"));
		Assert.equals(-1, search("zzab", re));
		Assert.equals("aab", join(split("aab", re)));
		Assert.equals(1, split("", re).length);
		Assert.equals(0, split("abc", re, 0).length);
	}

	#if !flash
	public function test_nullArguments()
	{
		// OpenFL's entry points take a null subject as an empty string, and a null replacement as "null", as AS3's
		// String(null) is
		var re = new RegExp("^$|a", "g");
		Assert.equals(1, new RegExp("^$").match(null).groups.length);
		Assert.equals(0, re.match(null).groups.length);
		Assert.equals("null", re.replace(null, null));
		Assert.equals("bnullc", new RegExp("a").replace("bac", null));
		Assert.equals("x", re.replace(null, "x"));
		Assert.equals("", re.replaceFunction(null, function(arguments) return "x"));
		Assert.equals(0, re.search(null));
		Assert.equals(1, re.split(null).length);
		Assert.equals("", re.split(null)[0]);
		Assert.isNull(new RegExp("a").match(null));
		Assert.equals("", new RegExp("").exec(null).groups[0]);
		Assert.isTrue(new RegExp("^$").test(null));
	}
	#end

	// Helpers: OpenFL's entry points, or Flash Player's String methods on Flash

	private static function match(subject:String, re:RegExp):Dynamic
	{
		#if flash
		var text:Dynamic = subject;
		return text.match(re);
		#else
		return re.match(subject);
		#end
	}

	private static function replace(subject:String, re:RegExp, replacement:String):String
	{
		#if flash
		var text:Dynamic = subject;
		return text.replace(re, replacement);
		#else
		return re.replace(subject, replacement);
		#end
	}

	private static function replaceFunction(subject:String, re:RegExp, replacer:Array<Dynamic>->String):String
	{
		#if flash
		var text:Dynamic = subject;
		return text.replace(re, Reflect.makeVarArgs(replacer));
		#else
		return re.replaceFunction(subject, replacer);
		#end
	}

	private static function search(subject:String, re:RegExp):Int
	{
		#if flash
		var text:Dynamic = subject;
		return text.search(re);
		#else
		return re.search(subject);
		#end
	}

	private static function split(subject:String, re:RegExp, limit:UInt = 0xFFFFFFFF):Array<String>
	{
		#if flash
		var text:Dynamic = subject;
		return text.split(re, limit);
		#else
		return re.split(subject, limit);
		#end
	}

	/**
		Values joined with commas, as ActionScript 3.0's Array does it: null
		as an empty string.
	**/
	private static function join(values:Array<Dynamic>):String
	{
		return [for (value in values) value == null ? "" : Std.string(value)].join(",");
	}

	private static function show(result:Dynamic):String
	{
		if (result == null) return "null";
		#if flash
		// Flash Player's Array, joined as its toString() joins it
		if ((result is Array)) return (result : Array<Dynamic>).join(",");
		#end
		return Std.string(result);
	}
}
