package;

import openfl.data.SQLConnection;
import openfl.data.SQLResult;
import openfl.data.SQLStatement;
import openfl.errors.Error;
import openfl.errors.SQLError;
import openfl.utils.ByteArray;
import openfl.utils.Object;
import openfl.xml.XML;
import openfl.xml.XMLList;
import utest.Assert;
import utest.Test;

/**
	What the tests of the SQL classes share. The results of statements and the
	errors are compared as texts, which AIR 32 gave for the same statements: the
	tests run there too.
**/
class SQLTest extends Test
{
	/**
		What a statement gives: its rows, `rowsAffected` and `lastInsertRowID`, or
		its error.
	**/
	private function __run(connection:SQLConnection, sql:String, parameters:Dynamic = null):String
	{
		try
		{
			var result = __query(connection, sql, parameters);
			return describe(result.data) + " " + result.rowsAffected + " " + result.lastInsertRowID;
		}
		catch (e:Dynamic)
		{
			return describeError(e);
		}
	}

	private function __check(connection:SQLConnection, sql:String, parameters:Dynamic, expected:String, ?pos:haxe.PosInfos):Void
	{
		var found = __run(connection, sql, parameters);
		if (expected == null) return;
		Assert.equals(expected, found, sql + ": expected " + expected + " but it is " + found, pos);
	}

	private function __getError(method:Void->Void):String
	{
		try
		{
			method();
		}
		catch (e:Dynamic)
		{
			return describeError(e);
		}
		return "no error";
	}

	private function __query(connection:SQLConnection, sql:String, parameters:Dynamic = null):SQLResult
	{
		var statement = new SQLStatement();
		statement.sqlConnection = connection;
		statement.text = sql;
		setParameters(statement, parameters);
		statement.execute();
		return statement.getResult();
	}

	/**
		An array holds the values of parameters without names, an object those of
		parameters with names, each without its colon.
	**/
	public static function setParameters(statement:SQLStatement, parameters:Dynamic):Void
	{
		if (parameters == null) return;
		if (#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (parameters, Array))
		{
			var values:Array<Dynamic> = parameters;
			for (i in 0...values.length)
			{
				var parameters:Object = statement.parameters;
				parameters[i] = values[i];
			}
			return;
		}
		for (name in Reflect.fields(parameters))
		{
			var value:Dynamic = Reflect.field(parameters, name);
			var parameters:Object = statement.parameters;
			parameters[":" + name] = value;
		}
	}

	public static function describe(value:Dynamic):String
	{
		if (value == null) return "null";
		if (isOfType(value, String)) return "'" + value + "'";
		if (isOfType(value, Bool)) return value ? "true" : "false";
		if (isOfType(value, Float))
		{
			// The targets write a number in different ways
			var number:Float = value;
			return number == Math.ffloor(number) ? describeWhole(number) : Std.string(Math.fround(number * 1e6) / 1e6);
		}
		if (isOfType(value, Date)) return "Date(" + DateTools.format(value, "%Y-%m-%d %H:%M:%S") + ")";
		if (isOfType(value, ByteArrayData))
		{
			var bytes:ByteArray = cast value;
			var digits = "";
			for (i in 0...bytes.length)
			{
				digits += StringTools.hex(bytes[i], 2);
			}
			return "ByteArray(" + digits + ")";
		}
		if (isOfType(value, #if flash flash.xml.XML #else openfl.xml._internal.E4XNode #end)) return "XML(" + strip((value : XML).toXMLString()) + ")";
		if (isOfType(value, #if flash flash.xml.XMLList #else openfl.xml._internal.E4XList #end)) return "XMLList(" + strip((value : XMLList).toXMLString()) + ")";
		if (isOfType(value, Array)) return "[" + [for (item in (value : Array<Dynamic>)) describe(item)].join(", ") + "]";
		var names = Reflect.fields(value);
		names.sort(Reflect.compare);
		return "{" + [for (name in names) name + ": " + describe(Reflect.field(value, name))].join(", ") + "}";
	}

	/**
		The kind of an error, its number and what a SQLError adds to it. AIR leaves
		an old `detailID` in the errors for a constraint, which are not compared.
	**/
	public static function describeError(error:Dynamic):String
	{
		if (isOfType(error, SQLError))
		{
			var sqlError:SQLError = error;
			var details = StringTools.replace(sqlError.details#if !flash () #end, "\n", "|");
			if (sqlError.errorID == 3131 || sqlError.errorID == 3132) return "SQLError " + sqlError.errorID + " " + details;
			return "SQLError " + sqlError.errorID + " " + sqlError.detailID + " " + details + " [" + sqlError.detailArguments.join(", ") + "]";
		}
		if (isOfType(error, Error))
		{
			var name = Type.getClassName(Type.getClass(error));
			return name.substr(name.lastIndexOf(".") + 1) + " " + (error : Error).message;
		}
		return Std.string(error);
	}

	private static function describeWhole(number:Float):String
	{
		if (number < 0) return "-" + describeWhole(number * -1.0);
		if (number < 1e9) return Std.string(Std.int(number));
		return describeWhole(Math.ffloor(number / 1e9)) + StringTools.lpad(Std.string(Std.int(number % 1e9)), "0", 9);
	}

	private static function isOfType(value:Dynamic, type:Dynamic):Bool
	{
		return #if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (value, type);
	}

	private static function strip(xml:String):String
	{
		return ~/\n */g.replace(xml, "");
	}
}
