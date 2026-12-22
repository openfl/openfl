package openfl.utils._internal;

#if !flash
import openfl.errors.Error;

/**
	What AMF reads and writes of a class: its sealed members.

	Flash Player writes the public variables of an object, and its properties
	that have a getter and a setter. Haxe's reflection gives a class's fields
	without saying which of them are private, so a field whose name starts with
	`_` counts as private, as Haxe code names them. A class with `@:rtti` says
	itself which fields are public, and is taken at its word.
**/
@:noCompletion
@SuppressWarnings("checkstyle:Dynamic")
class AMFClass
{
	@:noCompletion private static var __classes:Map<String, AMFClass> = new Map();

	public var name:String;

	/**
		The properties with a getter and a setter. They are written after the
		variables, so that an object that reads them back has its variables by
		then: a Rectangle's `top` changes its `height` otherwise.
	**/
	@:noCompletion private var __accessors:Array<String>;

	@:noCompletion private var __declared:Map<String, Bool>;
	@:noCompletion private var __fields:Array<String>;
	@:noCompletion private var __isError:Bool;
	@:noCompletion private var __readOnly:Map<String, Bool>;

	@:noCompletion private function new(type:Class<Dynamic>, name:String)
	{
		this.name = name;
		__accessors = [];
		__declared = new Map();
		__fields = [];
		__readOnly = new Map();

		var isPublic = __getAccess(type);
		var fields = Type.getInstanceFields(type);
		// reflection gives them in another order on each target
		fields.sort(Reflect.compare);

		for (field in fields)
		{
			__declared.set(field, true);
			if (StringTools.startsWith(field, "set_"))
			{
				// some targets list one that has no getter among an object's own
				__declared.set(field.substr(4), true);
			}
			else if (StringTools.startsWith(field, "get_"))
			{
				var property = field.substr(4);
				__declared.set(property, true);
				if (fields.indexOf("set_" + property) == -1)
				{
					__readOnly.set(property, true);
				}
				else if (__isPublic(property, isPublic))
				{
					__accessors.push(property);
				}
			}
		}

		for (field in fields)
		{
			if (!__readOnly.exists(field) && __accessors.indexOf(field) == -1 && __isPublic(field, isPublic)) __fields.push(field);
		}

		__isError = __extendsError(type);
		if (__isError)
		{
			// an Error's message is read-only in Haxe, and its errorID in Flash
			__fields.remove("errorID");
			__fields.remove("message");
			__accessors.push("message");
		}
	}

	/**
		What AMF needs to know of a class, or null for an object of a class
		that is not Haxe's, which is written as an anonymous object is.
	**/
	public static function of(type:Class<Dynamic>):AMFClass
	{
		var name = Type.getClassName(type);
		#if js
		if (name == null) return null;
		#end
		var result = __classes.get(name);
		if (result == null)
		{
			result = new AMFClass(type, name);
			__classes.set(name, result);
		}
		return result;
	}

	/**
		The names of the sealed members of an object of this class.
	**/
	public function getSealedNames(object:Dynamic):Array<String>
	{
		// a method and a variable that holds a function both read as a
		// function, but only the variable is a field of the object itself
		var own = Reflect.fields(object);
		var names = [
			for (field in __fields)
				if (own.indexOf(field) != -1 || !Reflect.isFunction(Reflect.field(object, field))) field
		];
		return names.concat(__accessors);
	}

	/**
		The names of the properties that were added to an object of this class.
	**/
	public function getDynamicNames(object:Dynamic):Array<String>
	{
		return [
			for (field in Reflect.fields(object))
				if (!__declared.exists(field) && __accessors.indexOf(field) == -1) field
		];
	}

	/**
		Sets a member of an object of this class to a value that was read. As in
		Flash Player, a value that the member does not take is left out.
	**/
	public function setMember(object:Dynamic, name:String, value:Dynamic):Void
	{
		if (__isError && name == "message")
		{
			Reflect.setField(object, #if (js || haxe_ver < "4.1.0") "message" #else "__exceptionMessage" #end, value);
			return;
		}

		if (__readOnly.exists(name)) return;

		// setting a method would replace it on some targets
		if (__declared.exists(name)
			&& Reflect.isFunction(Reflect.field(object, name))
			&& Reflect.fields(object).indexOf(name) == -1) return;

		try
		{
			Reflect.setProperty(object, name, value);
		}
		catch (e:Dynamic)
		{
			Log.warn("Cannot set " + name + " on " + this.name + ": " + Std.string(e));
		}
	}

	@:noCompletion private static function __extendsError(type:Class<Dynamic>):Bool
	{
		while (type != null)
		{
			if (type == Error) return true;
			type = Type.getSuperClass(type);
		}
		return false;
	}

	@:noCompletion private static function __isPublic(field:String, access:Map<String, Bool>):Bool
	{
		if (access.exists(field)) return access.get(field);
		return !StringTools.startsWith(field, "_");
	}

	/**
		Which fields of a class are public, for those that `@:rtti` tells of.
	**/
	@:noCompletion private static function __getAccess(type:Class<Dynamic>):Map<String, Bool>
	{
		var access = new Map<String, Bool>();
		while (type != null)
		{
			var info:String = Reflect.field(type, "__rtti");
			if (info != null)
			{
				for (field in Xml.parse(info).firstElement().elements())
				{
					access.set(field.nodeName, field.exists("public"));
				}
			}
			type = Type.getSuperClass(type);
		}
		return access;
	}
}
#end
