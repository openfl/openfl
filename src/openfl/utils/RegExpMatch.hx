package openfl.utils;

#if !flash
/**
	The result of a successful `RegExp.exec()`: what Flash Player gives as an
	Array with `index` and `input` properties.

	`groups[0]` is the whole match and `groups[n]` the substring the nth
	parenthetical group matched, or null for a group that took no part in the
	match (`undefined` in ActionScript 3.0). `index` is the position of the
	match in `input`, counted in Unicode characters, as Flash Player counts
	it.

	When the source of the regular expression has a group named with
	`(?P<name>...)`, `names` and `namedValues` hold each name and the text it
	matched (an empty string when the group took no part), in the order in
	which Flash Player sets them as properties of the result: by name, and a
	later entry for the same name replaces an earlier one.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class RegExpMatch
{
	/**
		The whole match, then the substring each group matched, null for a
		group that took no part in the match.
	**/
	public var groups(default, null):Array<String>;

	/**
		The position of the match in `input`, counted in Unicode characters.
		-1 in the result of `RegExp.match()` for a global regular expression,
		which has no index.
	**/
	public var index(default, null):Int;

	/**
		The string that was searched. Null in the result of `RegExp.match()`
		for a global regular expression, which has no input.
	**/
	public var input(default, null):String;

	/**
		The number of entries in `groups`.
	**/
	public var length(default, null):Int;

	/**
		The names of the named groups, in the order in which Flash Player sets
		them as properties of the result. Empty unless the source of the
		regular expression contains `(?P<`.
	**/
	public var names(default, null):Array<String>;

	/**
		The text matched by the group named by the entry of the same position
		in `names`, an empty string for a group that took no part.
	**/
	public var namedValues(default, null):Array<String>;

	@:noCompletion public function new(groups:Array<String>, index:Int, input:String, names:Array<String>, namedValues:Array<String>)
	{
		this.groups = groups;
		length = groups.length;
		this.index = index;
		this.input = input;
		this.names = names;
		this.namedValues = namedValues;
	}

	/**
		The text matched by the group of a name, as the property of that name
		reads on Flash Player's result, or null when no group has the name.
	**/
	public function named(name:String):String
	{
		var value:String = null;
		for (i in 0...names.length)
		{
			if (names[i] == name) value = namedValues[i];
		}
		return value;
	}

	/**
		The groups separated by commas, a group that took no part as an empty
		string, as an ActionScript 3.0 Array converts to a string.
	**/
	public function toString():String
	{
		var buffer = new StringBuf();
		for (i in 0...groups.length)
		{
			if (i > 0) buffer.add(",");
			if (groups[i] != null) buffer.add(groups[i]);
		}
		return buffer.toString();
	}
}
#end
