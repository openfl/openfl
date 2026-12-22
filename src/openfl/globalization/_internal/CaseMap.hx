package openfl.globalization._internal;

#if (!flash && !(js && html5))
/**
	The upper and lower case of characters, for StringTools on targets where no
	browser knows them.

	The tables were read from AIR 32 on Windows, whose mappings are one character
	to one, but for the sharp s.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:noCompletion class CaseMap
{
	/**
		Runs of upper case letters: the first one, how many there are, the step
		from one to the next, and what to add for the lower case letter.
	**/
	private static var PAIRS:String = "65 26 1 32|192 23 1 32|216 7 1 32|256 24 2 1|306 3 2 1|313 8 2 1|330 23 2 1|376 1 1 -121|377 3 2 1|385 1 1 210|386 2 2 1|390 1 1 206|391 1 1 1|"
		+ "393 2 1 205|395 1 1 1|398 1 1 79|399 1 1 202|400 1 1 203|401 1 1 1|403 1 1 205|404 1 1 207|406 1 1 211|407 1 1 209|408 1 1 1|412 1 1 211|413 1 1 213|"
		+ "415 1 1 214|416 3 2 1|422 1 1 218|423 1 1 1|425 1 1 218|428 1 1 1|430 1 1 218|431 1 1 1|433 2 1 217|435 2 2 1|439 1 1 219|440 1 1 1|444 1 1 1|"
		+ "452 1 1 2|455 1 1 2|458 1 1 2|461 8 2 1|478 9 2 1|497 1 1 2|500 1 1 1|502 1 1 -97|503 1 1 -56|504 20 2 1|544 1 1 -130|546 9 2 1|570 1 1 10795|"
		+ "571 1 1 1|573 1 1 -163|574 1 1 10792|577 1 1 1|579 1 1 -195|580 1 1 69|581 1 1 71|582 5 2 1|880 2 2 1|886 1 1 1|902 1 1 38|904 3 1 37|908 1 1 64|"
		+ "910 2 1 63|913 17 1 32|931 9 1 32|975 1 1 8|984 12 2 1|1015 1 1 1|1017 1 1 -7|1018 1 1 1|1021 3 1 -130|1024 16 1 80|1040 32 1 32|1120 17 2 1|"
		+ "1162 27 2 1|1216 1 1 15|1217 7 2 1|1232 42 2 1|1329 38 1 48|4256 38 1 7264|7680 75 2 1|7840 48 2 1|7944 8 1 -8|7960 6 1 -8|7976 8 1 -8|7992 8 1 -8|"
		+ "8008 6 1 -8|8025 4 2 -8|8040 8 1 -8|8072 8 1 -8|8088 8 1 -8|8104 8 1 -8|8120 2 1 -8|8122 2 1 -74|8124 1 1 -9|8136 4 1 -86|8140 1 1 -9|8152 2 1 -8|"
		+ "8154 2 1 -100|8168 2 1 -8|8170 2 1 -112|8172 1 1 -7|8184 2 1 -128|8186 2 1 -126|8188 1 1 -9|8498 1 1 28|8544 16 1 16|8579 1 1 1|9398 26 1 26|"
		+ "11264 47 1 48|11360 1 1 1|11362 1 1 -10743|11363 1 1 -3814|11364 1 1 -10727|11367 3 2 1|11373 1 1 -10780|11374 1 1 -10749|11375 1 1 -10783|"
		+ "11378 1 1 1|11381 1 1 1|11392 50 2 1|42560 16 2 1|42594 6 2 1|42624 12 2 1|42786 7 2 1|42802 31 2 1|42873 2 2 1|42877 1 1 -35332|42878 5 2 1|"
		+ "42891 1 1 1|65313 26 1 32|66560 40 1 40";

	/**
		Runs of letters with an upper case letter whose lower case is another.
	**/
	private static var UPPER_ONLY:String = "181 1 1 743|305 1 1 -232|383 1 1 -300|453 1 1 -1|456 1 1 -1|459 1 1 -1|498 1 1 -1|837 1 1 84|962 1 1 -31|976 1 1 -62|977 1 1 -57|981 1 1 -47|"
		+ "982 1 1 -54|1008 1 1 -86|1009 1 1 -80|1013 1 1 -96|7835 1 1 -59|8126 1 1 -7205";

	/**
		Runs of letters with a lower case letter whose upper case is another.
	**/
	private static var LOWER_ONLY:String = "304 1 1 -199|453 1 1 1|456 1 1 1|459 1 1 1|498 1 1 1|978 1 1 -13|979 1 1 -6|980 1 1 -9|1012 1 1 -60|7838 1 1 -7615|8486 1 1 -7517|8490 1 1 -8383|"
		+ "8491 1 1 -8262";

	private static inline var SHARP_S:Int = 0xDF;
	private static inline var DOTLESS_I:Int = 0x131;
	private static inline var DOTTED_I:Int = 0x130;

	private static var __lower:Map<Int, Int>;
	private static var __upper:Map<Int, Int>;

	/**
		Tells whether a language has an i with a dot and one without, each in
		both cases.
	**/
	public static function hasDottedPairs(locale:String):Bool
	{
		return ~/^(tr|az)\b/.match(locale);
	}

	public static function getLowerCase(code:Int):Int
	{
		__load();
		var lower = __lower.get(code);
		return lower == null ? code : lower;
	}

	public static function getUpperCase(code:Int):Int
	{
		__load();
		var upper = __upper.get(code);
		return upper == null ? code : upper;
	}

	public static function toLowerCase(text:String, dottedPairs:Bool):String
	{
		var result = new StringBuf();
		for (code in CodePoints.split(text))
		{
			result.add(CodePoints.toString(dottedPairs && code == "I".code ? DOTLESS_I : getLowerCase(code)));
		}
		return result.toString();
	}

	public static function toUpperCase(text:String, dottedPairs:Bool):String
	{
		var result = new StringBuf();
		for (code in CodePoints.split(text))
		{
			if (code == SHARP_S) result.add("SS");
			else
				result.add(CodePoints.toString(dottedPairs && code == "i".code ? DOTTED_I : getUpperCase(code)));
		}
		return result.toString();
	}

	private static function __load():Void
	{
		if (__lower != null) return;
		__lower = new Map();
		__upper = new Map();
		__read(PAIRS, __lower, __upper);
		__read(LOWER_ONLY, __lower);
		__read(UPPER_ONLY, __upper);
	}

	private static function __read(table:String, to:Map<Int, Int>, back:Map<Int, Int> = null):Void
	{
		for (run in table.split("|"))
		{
			var values = [for (value in run.split(" ")) Std.parseInt(value)];
			for (i in 0...values[1])
			{
				var code = values[0] + i * values[2];
				to.set(code, code + values[3]);
				if (back != null) back.set(code + values[3], code);
			}
		}
	}
}
#end
