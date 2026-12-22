package openfl.system;

#if !flash
import openfl.errors.Error;
import openfl.utils.ByteArray;
import openfl.Lib;
import openfl.Vector;

/**
	The ApplicationDomain class is a container for discrete groups of class
	definitions. Application domains are used to partition classes that are in
	the same security domain. They allow multiple definitions of the same
	class to exist and allow children to reuse parent definitions.
	Application domains are used when an external SWF file is loaded through
	the Loader class. All ActionScript 3.0 definitions in the loaded SWF file
	are stored in the application domain, which is specified by the
	`applicationDomain` property of the LoaderContext object that you pass as
	a `context` parameter of the Loader object's `load()` or `loadBytes()`
	method. The LoaderInfo object also contains an `applicationDomain`
	property, which is read-only.

	All code in a SWF file is defined to exist in an application domain. The
	current application domain is where your main application runs. The system
	domain contains all application domains, including the current domain,
	which means that it contains all Flash Player classes.

	Every application domain, except the system domain, has an associated
	parent domain. The parent domain of your main application's application
	domain is the system domain. Loaded classes are defined only when their
	parent doesn't already define them. You cannot override a loaded class
	definition with a newer definition.

	For usage examples of application domains, see the _OpenFL
	Developer's Guide_.

	The `ApplicationDomain()` constructor function allows you to create an
	ApplicationDomain object.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class ApplicationDomain
{
	/**
		Gets the minimum memory object length required to be used as
		ApplicationDomain.domainMemory.
	**/
	public static var MIN_DOMAIN_MEMORY_LENGTH(default, null):UInt = 1024;

	/**
		Gets the current application domain in which your code is executing.
	**/
	public static var currentDomain(default, null) = new ApplicationDomain(null);

	// The current domain's domainMemory, static as only the domain the code runs in holds one; ByteArray reads it to
	// refuse a length below the minimum while it is domain memory
	@:noCompletion private static var __domainMemory:ByteArray;

	/**
		Gets and sets the object on which domain-global memory operations will
		operate within this ApplicationDomain.

		The ByteArray must be at least `MIN_DOMAIN_MEMORY_LENGTH` bytes long:
		a shorter one throws an Error (#1504) and leaves `domainMemory` as it
		was. `null` takes the domain memory away. The property holds the
		ByteArray itself, so a later change of its length is seen; while it is
		domain memory, setting its length below `MIN_DOMAIN_MEMORY_LENGTH`, or
		calling its `clear()` method, throws a RangeError (#1506).

		As in AIR, only the current domain holds domain memory: on another
		ApplicationDomain object, setting `domainMemory` changes nothing and
		reading it gives `null`.

		The domain memory operations themselves are not part of the API: a
		compiler of ActionScript 3.0 code reads and writes the ByteArray in
		their place.
	**/
	public var domainMemory(get, set):ByteArray;

	/**
		Gets the parent domain of this application domain.
	**/
	public var parentDomain(default, null):ApplicationDomain;

	/**
		Creates a new application domain.

		@param parentDomain If no parent domain is passed in, this application
							domain takes the system domain as its parent.
	**/
	public function new(parentDomain:ApplicationDomain = null)
	{
		if (parentDomain != null)
		{
			this.parentDomain = parentDomain;
		}
		else
		{
			this.parentDomain = currentDomain;
		}
	}

	/**
		Gets a public definition from the specified application domain. The
		definition can be that of a class, a namespace, or a function.

		@param name The name of the definition.
		@return The object associated with the definition.
		@throws ReferenceError No public definition exists with the specified
							   name.
	**/
	public function getDefinition(name:String):Class<Dynamic>
	{
		if (parentDomain != null)
		{
			return null;
		}
		return Lib.getDefinitionByName(name);
	}

	/**
		Gets the names of the public definitions of the specified application
		domain, as `getDefinition()` takes them.

		The names are those of the classes the program holds when it runs. The
		classes of OpenFL and of Haxe are compiled into the program, so theirs
		are among them, and a class that dead code elimination removed is not.
		They are sorted, and have a dot between the package and the class, as
		those that `Lib.getQualifiedClassName()` gives.

		Only the current domain holds definitions. Another one gives an empty
		list.

		@return A Vector of the names.
	**/
	public function getQualifiedDefinitionNames():Vector<String>
	{
		var names:Array<String> = [];

		#if cpp
		names = untyped __global__.__hxcpp_get_class_list();
		#elseif neko
		__addNames(untyped neko.Boot.__classes, "", names);
		#elseif hl
		var keys = @:privateAccess Type.allTypes.keysArray();
		for (i in 0...keys.length)
		{
			names.push(@:privateAccess String.fromUCS2(keys[i]));
		}
		#elseif js
		names = Reflect.fields(untyped #if haxe4 js.Syntax.code #else __js__ #end ("$hxClasses"));
		#end

		// These tables have the enums as well, and are the same for a domain that holds none of it
		names = names.filter(hasDefinition);
		names.sort(Reflect.compare);

		return Vector.ofArray(names);
	}

	/**
		Checks to see if a public definition exists within the specified
		application domain. The definition can be that of a class, a
		namespace, or a function.

		@param name The name of the definition.
		@return A value of `true` if the specified definition exists;
				otherwise, `false`.
	**/
	public function hasDefinition(name:String):Bool
	{
		if (parentDomain != null)
		{
			return false;
		}
		return Lib.getDefinitionByName(name) != null;
	}

	#if neko
	// Neko keeps the classes in an object for each package, one in another
	@:noCompletion private function __addNames(container:Dynamic, prefix:String, names:Array<String>):Void
	{
		for (field in Reflect.fields(container))
		{
			var value:Dynamic = Reflect.field(container, field);

			if (Reflect.hasField(value, "__name__"))
			{
				names.push(prefix + field);
			}
			else if (!Reflect.hasField(value, "__ename__"))
			{
				__addNames(value, prefix + field + ".", names);
			}
		}
	}
	#end

	// Get & Set Methods
	@:noCompletion private function get_domainMemory():ByteArray
	{
		return this == currentDomain ? __domainMemory : null;
	}

	@:noCompletion private function set_domainMemory(value:ByteArray):ByteArray
	{
		if (this != currentDomain)
		{
			return value;
		}

		if (value != null && value.length < MIN_DOMAIN_MEMORY_LENGTH)
		{
			throw new Error("Error #1504: End of file.", 1504);
		}

		return __domainMemory = value;
	}
}
#else
typedef ApplicationDomain = flash.system.ApplicationDomain;
#end
