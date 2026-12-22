package openfl.utils;

#if !flash
import openfl.errors.IllegalOperationError;

/**
	The Proxy class lets you decide what it means to use the properties of an
	object: to get, set, call or delete one, to ask if there is one, or to go
	through all of them.

	Extend this class, and override the methods for what your objects are to
	do. Every method that is not overridden throws an IllegalOperationError,
	except for `isAttribute()`. The Proxy class itself has no use.

	In ActionScript 3.0 these methods are in the namespace `flash_proxy`, and
	the player calls them for an expression such as `proxy.name`. Haxe has no
	such namespace, and its compiler does not call them for the fields of an
	object: they are methods to be called. They are there for code that knows a
	Proxy, and for compilers that translate ActionScript 3.0.

	A name is a String or a QName. A compiler gives a QName where
	ActionScript 3.0 has the name of a property in the code.

	When a Proxy is written with `writeObject()`, `nextNameIndex()`,
	`nextName()` and `nextValue()` give its dynamic properties, if they are
	overridden.

	@see `openfl.utils.QName`
**/
@:access(openfl.utils.QName)
@SuppressWarnings("checkstyle:Dynamic")
class Proxy
{
	/**
		Creates a new Proxy object. Extend the class instead.
	**/
	public function new() {}

	#if (haxe_ver >= 4.2)
	/**
		Called for a method of the object that the class does not have. When
		it is overridden, it can call a function for the name, or do something
		of its own.

		@param name     The name of the method.
		@param restArgs What the method was called with.
		@return What the method returns.
		@throws IllegalOperationError The method is not overridden.
	**/
	public function callProperty(name:Dynamic, ...restArgs:Dynamic):Dynamic
	{
		return __notImplemented(2090, "callProperty");
	}
	#else
	public function callProperty(name:Dynamic, p1:Dynamic = null, p2:Dynamic = null, p3:Dynamic = null, p4:Dynamic = null, p5:Dynamic = null):Dynamic
	{
		return __notImplemented(2090, "callProperty");
	}
	#end

	/**
		Called when a property of the object is deleted.

		@param name The name of the property.
		@return True if the property was deleted.
		@throws IllegalOperationError The method is not overridden.
	**/
	public function deleteProperty(name:Dynamic):Bool
	{
		return __notImplemented(2092, "deleteProperty");
	}

	/**
		Called for the descendant operator of ActionScript 3.0, `proxy..name`.

		@param name The name of the property to look for below the object.
		@return What the operator gives.
		@throws IllegalOperationError The method is not overridden.
	**/
	public function getDescendants(name:Dynamic):Dynamic
	{
		return __notImplemented(2093, "getDescendants");
	}

	/**
		Called for the value of a property that the class does not have.

		@param name The name of the property.
		@return The value of the property.
		@throws IllegalOperationError The method is not overridden.
	**/
	public function getProperty(name:Dynamic):Dynamic
	{
		return __notImplemented(2088, "getProperty");
	}

	/**
		Called to find out if the object has a property.

		@param name The name of the property.
		@return True if the object has it.
		@throws IllegalOperationError The method is not overridden.
	**/
	public function hasProperty(name:Dynamic):Bool
	{
		return __notImplemented(2091, "hasProperty");
	}

	/**
		If a name that one of the other methods was given is that of an
		attribute, as in `proxy.@name` in ActionScript 3.0.

		@param name The name.
		@return True if it is the name of an attribute. A string never is, also
				when it starts with `@`.
	**/
	public function isAttribute(name:Dynamic):Bool
	{
		return (name is QName) && (name : QName).__isAttribute;
	}

	/**
		Called for the name of a property when the properties are gone through.

		@param index The number of the property, which `nextNameIndex()` gave.
		@return The name of the property.
		@throws IllegalOperationError The method is not overridden.
	**/
	public function nextName(index:Int):String
	{
		return __notImplemented(2106, "nextName");
	}

	/**
		Called for the number of the next property when the properties are gone
		through.

		@param index The number of the property before it, or 0 at the start.
		@return The number of the next property, or 0 if there is none.
		@throws IllegalOperationError The method is not overridden.
	**/
	public function nextNameIndex(index:Int):Int
	{
		return __notImplemented(2105, "nextNameIndex");
	}

	/**
		Called for the value of a property when the properties are gone through.

		@param index The number of the property, which `nextNameIndex()` gave.
		@return The value of the property.
		@throws IllegalOperationError The method is not overridden.
	**/
	public function nextValue(index:Int):Dynamic
	{
		return __notImplemented(2107, "nextValue");
	}

	/**
		Called to change a property that the class does not have.

		@param name  The name of the property.
		@param value The value to give it.
		@throws IllegalOperationError The method is not overridden.
	**/
	public function setProperty(name:Dynamic, value:Dynamic):Void
	{
		__notImplemented(2089, "setProperty");
	}

	@:noCompletion private static function __notImplemented(id:Int, method:String):Dynamic
	{
		throw new IllegalOperationError("Error #" + id + ": The Proxy class does not implement " + method + ". It must be overridden by a subclass.", id);
	}
}
#else
typedef Proxy = flash.utils.Proxy;
#end
