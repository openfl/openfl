package openfl.globalization._internal;

#if !flash
// openfl.globalization has a StringTools of its own
import StringTools;

/**
	A locale ID name in its parts, read the way Flash reads one: a language, a
	script, a region and variants divided by `-` or `_`, then keywords after `@` or
	`;`.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:noCompletion class LocaleName
{
	private static var TOKEN:EReg = ~/^[A-Za-z0-9]+/;
	private static var START:EReg = ~/^($|[-_@;])/;
	private static var LANGUAGE:EReg = ~/^[A-Za-z]{2,8}$/;
	private static var SCRIPT:EReg = ~/^[A-Za-z]{4}$/;
	private static var REGION:EReg = ~/^([A-Za-z]{2}|[0-9]{3})$/;
	private static var VARIANT:EReg = ~/^([A-Za-z]{2,}|[0-9][A-Za-z]{3})$/;
	private static var KEY:EReg = ~/^[A-Za-z]{2,}$/;
	private static var VALUE:EReg = ~/^[A-Za-z0-9_-]+/;
	private static var PLAIN_VALUE:EReg = ~/^([A-Za-z]{2}[A-Za-z0-9]*|[0-9]{2,})$/;

	/**
		The name with `-` for each `_` and each part in its usual case. A name
		that cannot be read is all in lower case.
	**/
	public var name(default, null):String;

	/**
		The language, or the whole name if it cannot be read.
	**/
	public var language(default, null):String;

	public var script(default, null):String = "";
	public var region(default, null):String = "";
	public var variant(default, null):String = "";
	public var keys(default, null):Array<String> = [];
	public var values(default, null):Array<String> = [];

	/**
		The keyword that the name has last, which may stand in `keys` already.
	**/
	public var lastKey(default, null):String;

	/**
		Whether the name could be read.
	**/
	public var valid(default, null):Bool;

	private var __head:String = "";
	private var __rest:String;

	public function new(text:String)
	{
		__rest = text;
		valid = __read() && (text == "" || language + script + region + variant != "" || keys.length > 0);
		name = __head + __rest;
		if (!valid)
		{
			name = name.toLowerCase();
			language = name;
			script = script.toLowerCase();
			region = region.toLowerCase();
			variant = variant.toLowerCase();
		}
	}

	/**
		The value of a keyword, or `null` for a keyword the name does not have.
	**/
	public function get(key:String):String
	{
		var index = keys.indexOf(key);
		return index < 0 ? null : values[index];
	}

	private function __read():Bool
	{
		var token = __peek(TOKEN);
		if (token == "" && !START.match(__rest)) return false;
		if (token != "" && !LANGUAGE.match(token)) return false;
		language = token.toLowerCase();
		__take(token, language);
		while (__at("-") || __at("_"))
		{
			__take("-", "-");
			token = __peek(TOKEN);
			// what follows the readable part of a name is left as it is
			if (token == "") return true;
			var place = script + region + variant;
			if (place == "" && SCRIPT.match(token))
			{
				script = token.charAt(0).toUpperCase() + token.substr(1).toLowerCase();
				__take(token, script);
			}
			else if (region + variant == "" && REGION.match(token))
			{
				region = token.toUpperCase();
				__take(token, region);
			}
			else if (VARIANT.match(token))
			{
				token = token.toUpperCase();
				variant += (variant == "" ? "" : "-") + token;
				__take(token, token);
			}
			else
			{
				return false;
			}
		}
		if (!__at("@") && !__at(";")) return true;
		// Flash writes keywords in small letters as long as all before them are plain, and keeps the others as they are
		var isPlain = true;
		do
		{
			var isFirst = keys.length == 0;
			// a keyword after a second @ does not count
			var isHidden = !isFirst && __at("@");
			var divider = __rest.charAt(0);
			__take(divider, divider);
			var key = __peek(TOKEN);
			if (key == "") return true;
			if (isFirst && !KEY.match(key)) return false;
			isPlain = isPlain && !isHidden && KEY.match(key);
			__take(key, isPlain ? key.toLowerCase() : key);
			if (isPlain) key = key.toLowerCase();
			var isAssigned = __at("=");
			var value = "";
			if (isAssigned)
			{
				__take("=", "=");
				value = StringTools.replace(__peek(VALUE), "_", "-");
				__take(value, value);
			}
			if (!isHidden)
			{
				lastKey = key;
				if (keys.indexOf(key) < 0)
				{
					keys.push(key);
					values.push(value);
				}
			}
			if (isAssigned && value == "") return true;
			isPlain = isPlain && PLAIN_VALUE.match(value);
		}
		while (__at(";") || __at("@"));
		return true;
	}

	private function __at(character:String):Bool
	{
		return StringTools.startsWith(__rest, character);
	}

	private function __peek(what:EReg):String
	{
		return what.match(__rest) ? what.matched(0) : "";
	}

	private function __take(token:String, written:String):Void
	{
		__head += written;
		__rest = __rest.substr(token.length);
	}
}
#end
