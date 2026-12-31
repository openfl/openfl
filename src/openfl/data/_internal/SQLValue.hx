package openfl.data._internal;

#if (!flash && (!flash_doc_gen || air_doc_gen))
import haxe.io.Bytes;
import openfl.errors.EOFError;
import openfl.net.ObjectEncoding;
import openfl.utils.ByteArray;
import openfl.utils.Endian;
import openfl.xml.XML;
import openfl.xml.XMLList;
import openfl.xml._internal.E4XList;
import openfl.xml._internal.E4XNode;

/**
	A value as SQLite stores it, made from the value of a parameter, and the
	other way round. Haxe's `sys.db` has no parameters, so a value goes into the
	statement as a literal.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:noCompletion class SQLValue
{
	/**
		The Julian day of the first of January 1970, at midnight.
	**/
	private static inline var EPOCH:Float = 2440587.5;

	private static inline var MILLISECONDS:Float = 86400000;

	/**
		The hexadecimal digits of the value if it is a blob, or `null`.
	**/
	public var blob(default, null):String;

	/**
		The value as an expression.
	**/
	public var literal(default, null):String;

	/**
		The value as an expression for a column that holds text, which is
		another one for a date.
	**/
	public var textLiteral(default, null):String;

	private function new(literal:String, textLiteral:String = null, blob:String = null)
	{
		this.literal = literal;
		this.textLiteral = textLiteral == null ? literal : textLiteral;
		this.blob = blob;
	}

	/**
		The value that AIR stores for the value of a parameter.
	**/
	public static function fromParameter(value:Dynamic):SQLValue
	{
		if (value == null) return new SQLValue("(NULL)");
		if ((value is Bool)) return new SQLValue(value ? "(1+0)" : "(0+0)");
		if ((value is Float)) return new SQLValue(fromNumber(value));
		if ((value is String)) return new SQLValue(fromString(value));
		if ((value is Date))
		{
			var day = getJulianDay(value);
			// AIR leaves out the time of midnight. It does so for every whole
			// minute, whose time would be lost, which is not taken over.
			var format = day - Math.ffloor(day) == 0.5 ? "%Y-%m-%d" : "%Y-%m-%d %H:%M:%f";
			return new SQLValue(fromNumber(day), "strftime('" + format + "', " + fromNumber(day) + ")");
		}
		if ((value is E4XNode)) return new SQLValue(fromString((value : XML).toXMLString()));
		if ((value is E4XList)) return new SQLValue(fromString((value : XMLList).toXMLString()));

		return fromBlob(__writeObject(value));
	}

	public static function fromBlob(digits:String):SQLValue
	{
		return new SQLValue("x'" + digits + "'", null, digits);
	}

	/**
		A blob as AMF 3 writes a ByteArray object that holds it.
	**/
	public static function wrap(digits:String):String
	{
		return __writeObject((ByteArray.fromBytes(__toBytes(digits)) : ByteArrayData));
	}

	/**
		A number as an expression with exactly that value. SQLite reads a
		decimal fraction with an error in the last digit, so one is written as a
		whole number times or over powers of two. The expression is never a
		number alone, which after `ORDER BY` would be the number of a column.
	**/
	public static function fromNumber(value:Float):String
	{
		if (Math.isNaN(value)) return "(NULL)";
		if (value == Math.POSITIVE_INFINITY) return "(9e999)";
		if (value == Math.NEGATIVE_INFINITY) return "(-9e999)";
		if (value >= -2147483648.0 && value <= 2147483647.0 && value == Math.ffloor(value)) return "(" + __toDigits(value) + "+0)";

		// Neko keeps a whole number an integer, whose arithmetic wraps
		var mantissa = value * 1.0;
		var operator_ = "*";
		var exponent = 0;
		// the largest whole number up to which every one is exact
		while (Math.abs(mantissa) > 9007199254740991.0)
		{
			mantissa /= 2;
			exponent++;
		}
		while (mantissa != Math.ffloor(mantissa))
		{
			mantissa *= 2;
			operator_ = "/";
			exponent++;
		}
		var buffer = new StringBuf();
		buffer.add("(" + __toDigits(mantissa));
		do
		{
			// in steps that are whole numbers for SQLite
			var step = Std.int(Math.min(exponent, 60));
			buffer.add(operator_ + __toDigits(Math.pow(2, step)) + ".0");
			exponent -= step;
		}
		while (exponent > 0);
		buffer.add(")");
		return buffer.toString();
	}

	public static function fromString(value:String):String
	{
		// AIR hands SQLite a string that ends with the first NUL
		var end = value.indexOf(String.fromCharCode(0));
		if (end != -1) value = value.substr(0, end);
		return "'" + value.split("'").join("''") + "'";
	}

	/**
		A value in the way SQLite's `quote()` writes it, except for a number
		with a fraction, which comes as it is.
	**/
	public static function parse(value:Dynamic):Dynamic
	{
		if (!(value is String)) return value;
		var text:String = value;
		switch (text.charAt(0))
		{
			case "N":
				return null;
			case "'":
				return text.substr(1, text.length - 2).split("''").join("'");
			case "X":
				return __toBytes(text.substr(2, text.length - 3));
			default:
				var number = Std.parseFloat(text);
				// not in one expression, which would be a Float again
				if (number >= -2147483648.0 && number <= 2147483647.0) return Std.int(number);
				return number;
		}
	}

	/**
		What AIR gives for a value read from a column with the affinity, or
		`SQLAffinity.NONE` for a column that is not read from a table.
	**/
	public static function toResult(value:Dynamic, affinity:Int, isRaw:Bool):Dynamic
	{
		if ((value is Bytes))
		{
			var bytes = ByteArray.fromBytes(value);
			bytes.objectEncoding = ObjectEncoding.AMF3;
			if (isRaw)
			{
				// as the bytes of any other ByteArray object that is read from AMF
				bytes.endian = Endian.BIG_ENDIAN;
				return (bytes : ByteArrayData);
			}
			try
			{
				return bytes.readObject();
			}
			catch (e:Dynamic)
			{
				throw new EOFError("Error #2030: End of file was encountered.", 2030);
			}
		}
		switch (affinity)
		{
			case SQLAffinity.BOOLEAN:
				if ((value is Float)) return value != 0;
				// from a table of another program: AIR stores no text here
				if ((value is String)) return value != "";
			case SQLAffinity.DATE:
				if ((value is Float)) return getDate(value);
			case SQLAffinity.XML:
				if ((value is String)) return __parseXML(value, false);
			case SQLAffinity.XML_LIST:
				if ((value is String)) return __parseXML(value, true);
			default:
		}
		return value;
	}

	/**
		The Julian day of a date, in local time as AIR stores it.
	**/
	public static function getJulianDay(date:Date):Float
	{
		var time = date.getTime();
		var day = __getDay(date.getFullYear(), date.getMonth() + 1, date.getDate());
		var milliseconds = (date.getHours() * 60 + date.getMinutes()) * 60000.0 + date.getSeconds() * 1000.0;
		milliseconds += time - Math.ffloor(time / 1000) * 1000.0;
		return EPOCH + day + milliseconds / MILLISECONDS;
	}

	/**
		The date for a Julian day in local time, to the nearest millisecond, or
		`null` for a day that Haxe has no date for.
	**/
	public static function getDate(julianDay:Float):Date
	{
		var time = Math.ffloor((julianDay - EPOCH) * MILLISECONDS + 0.5);
		var day = Math.ffloor(time / MILLISECONDS);
		var seconds = Math.ffloor((time - day * MILLISECONDS) / 1000);
		var milliseconds = time - day * MILLISECONDS - seconds * 1000;

		// from days since 1970 to a year, month and day, in eras of 400 years
		day += 719468;
		var era = Math.ffloor(day / 146097);
		var dayOfEra = Std.int(day - era * 146097);
		var yearOfEra = Std.int((dayOfEra - Std.int(dayOfEra / 1460) + Std.int(dayOfEra / 36524) - Std.int(dayOfEra / 146096)) / 365);
		var dayOfYear = dayOfEra - (365 * yearOfEra + Std.int(yearOfEra / 4) - Std.int(yearOfEra / 100));
		var shifted = Std.int((5 * dayOfYear + 2) / 153);
		var month = (shifted + 2) % 12;
		var year = yearOfEra + era * 400 + Std.int(shifted / 10);
		if (year < 0 || year > 9999) return null;

		var second = Std.int(seconds);
		var date:Date = null;
		try
		{
			date = new Date(Std.int(year), month, dayOfYear - Std.int((153 * shifted + 2) / 5) + 1, Std.int(second / 3600), Std.int(second / 60) % 60,
				second % 60);
		}
		catch (e:Dynamic)
		{
			// Neko has the dates of the C library, which on Windows begin in 1970
			return null;
		}
		// hxcpp 4.3.2 has the same dates, and gives another one instead of an error.
		// The time zone makes less than a day of difference
		if (Math.abs(date.getTime() - time) > MILLISECONDS) return null;
		return Date.fromTime(date.getTime() + milliseconds);
	}

	/**
		The number of days from the first of January 1970 to a date.
	**/
	private static function __getDay(year:Int, month:Int, day:Int):Float
	{
		if (month <= 2) year--;
		var era = Math.ffloor(year / 400);
		var yearOfEra = Std.int(year - era * 400);
		var dayOfYear = Std.int((153 * (month > 2 ? month - 3 : month + 9) + 2) / 5) + day - 1;
		return era * 146097 + yearOfEra * 365 + Std.int(yearOfEra / 4) - Std.int(yearOfEra / 100) + dayOfYear - 719468;
	}

	private static function __parseXML(text:String, isList:Bool):Dynamic
	{
		// AIR gives the text itself for markup that is not well-formed
		try
		{
			return isList ? (new XMLList(text) : E4XList) : (new XML(text) : E4XNode);
		}
		catch (e:Dynamic)
		{
			return text;
		}
	}

	/**
		The hexadecimal digits of what `ByteArray.writeObject()` writes.
	**/
	private static function __writeObject(value:Dynamic):String
	{
		var bytes = new ByteArray();
		bytes.objectEncoding = ObjectEncoding.AMF3;
		bytes.writeObject(value);
		return (bytes : Bytes).sub(0, bytes.length).toHex();
	}

	private static function __toBytes(digits:String):Bytes
	{
		#if haxe4
		return Bytes.ofHex(digits);
		#else
		var bytes = Bytes.alloc(digits.length >> 1);
		for (i in 0...bytes.length)
		{
			bytes.set(i, Std.parseInt("0x" + digits.substr(i * 2, 2)));
		}
		return bytes;
		#end
	}

	/**
		The digits of a whole number of any size.
	**/
	private static function __toDigits(value:Float):String
	{
		// Neko's -value is the same number for the lowest integer
		if (value < 0) return "-" + __toDigits(value * -1.0);
		if (value < 1000000000) return Std.string(Std.int(value));
		var rest = value % 1000000000;
		return __toDigits((value - rest) / 1000000000) + StringTools.lpad(Std.string(Std.int(rest)), "0", 9);
	}
}
#end
