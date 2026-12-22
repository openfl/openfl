package openfl.data._internal;

#if !flash
/**
	One token of a SQL statement.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:noCompletion class SQLToken
{
	public static inline var BLOB:Int = 0;
	public static inline var NUMBER:Int = 1;
	public static inline var PARAMETER:Int = 2;

	/**
		A name in quotes, brackets or backticks.
	**/
	public static inline var QUOTED:Int = 3;

	public static inline var STRING:Int = 4;
	public static inline var SYMBOL:Int = 5;

	/**
		A keyword, or a name without quotes.
	**/
	public static inline var WORD:Int = 6;

	/**
		How many parentheses are open around the token. An opening parenthesis
		and the one that closes it have the depth of what is around them.
	**/
	public var depth:Int;

	public var end:Int;
	public var start:Int;
	public var text:String;
	public var type:Int;

	/**
		For a parameter, its place in the list of the statement's parameters.
	**/
	public var parameter:Int;

	/**
		The text in upper case if the token is a word, to compare with a
		keyword, and the text as it is for any other token.
	**/
	public var word:String;

	public function new(type:Int, text:String, start:Int, end:Int, depth:Int)
	{
		this.type = type;
		this.text = text;
		this.start = start;
		this.end = end;
		this.depth = depth;
		parameter = -1;
		word = type == WORD ? text.toUpperCase() : text;
	}

	/**
		The name that the token stands for, without its quotes.
	**/
	public function getName():String
	{
		if (!isQuoted()) return text;
		var quote = text.charAt(0);
		var inner = text.substring(1, text.length - 1);
		return quote == "[" ? inner : inner.split(quote + quote).join(quote);
	}

	public function isName():Bool
	{
		return type == WORD || isQuoted();
	}

	public function isQuoted():Bool
	{
		return type == QUOTED || type == STRING;
	}
}
#end
