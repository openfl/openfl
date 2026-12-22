package;

import openfl.errors.Error;
import openfl.errors.IOError;
import openfl.errors.RangeError;
import openfl.errors.TypeError;
import utest.Assert;
import utest.Test;

class ErrorTest extends Test
{
	public function test_errorID()
	{
		// TODO: Confirm functionality

		var error = new Error();
		var exists = error.errorID;

		Assert.notNull(exists);
	}

	// The expected values from here to test_message are what AIR 32 gives

	public function test_length()
	{
		Assert.equals(1, Error.length);
	}

	public function test_getErrorMessage()
	{
		var texts = [
			1000 => "The system is out of memory.",
			1002 => "Number.toPrecision has a range of 1 to 21. Number.toFixed and Number.toExponential have a range of 0 to 20. Specified value is not within expected range.",
			1006 => "%1 is not a function.",
			1007 => "Instantiation attempted on a non-constructor.",
			1009 => "Cannot access a property or method of a null object reference.",
			1015 => "Method %1 cannot set default xml namespace",
			1023 => "Stack overflow occurred.",
			1024 => "Stack underflow occurred.",
			1034 => "Type Coercion failed: cannot convert %1 to %2.",
			1069 => "Property %1 not found on %2 and there is no default value.",
			1077 => "Illegal read of write-only property %1 on %2.",
			1086 => "The %1 method only works on lists containing one item.",
			1087 => "Assignment to indexed XML is not allowed.",
			1088 => "The markup in the document following the root element must be well-formed.",
			1089 => "Assignment to lists with more than one item is not supported.",
			1118 => "Illegal cyclical loop between nodes.",
			1125 => "The index %1 is out of range %2.",
			1126 => "Cannot change the length of a fixed Vector.",
			1129 => "Cyclic structure cannot be converted to JSON string.",
			1131 => "Replacer argument to JSON stringifier must be an array or a two parameter function.",
			1132 => "Invalid JSON parse input.",
			1502 => "A script has executed for longer than the default timeout period of 15 seconds.",
			1504 => "End of file.",
			1506 => "The specified range is invalid.",
			1508 => "The value specified for argument %1 is invalid.",
			1511 => "Worker is already started.",
			1514 => "unlock() with no preceding matching lock().",
			1515 => "Invalid condition timeout value: %1.",
			1516 => "Condition cannot notify if associated mutex is not owned.",
			1517 => "Condition cannot notifyAll if associated mutex is not owned.",
			1518 => "Condition cannot wait if associated mutex is not owned.",
			1519 => "Condition cannot be initialized.",
			1520 => "Mutex cannot be initialized.",
			2004 => "One of the parameters is invalid.",
			2005 => "Parameter %1 is of the incorrect type. Should be type %2.",
			2006 => "The supplied index is out of bounds.",
			2007 => "Parameter %1 must be non-null.",
			2008 => "Parameter %1 must be one of the accepted values.",
			2012 => "%1 class cannot be instantiated.",
			2015 => "Invalid BitmapData.",
			2024 => "An object cannot be added as a child of itself.",
			2030 => "End of file was encountered.",
			2037 => "Functions called in incorrect sequence, or earlier call was unsuccessful.",
			2047 => "Security sandbox violation: %1: %2 cannot access %3.",
			2052 => "Only String arguments are permitted for allowDomain and allowInsecureDomain.",
			2058 => "There was an error decompressing the data.",
			2069 => "The Loader class does not implement this method.",
			2071 => "The Stage class does not implement this property or method.",
			2082 => "Connect failed because the object is already connected.",
			2083 => "Close failed because the object is not connected.",
			2084 => "The AMF encoding of the arguments cannot exceed 40K.",
			2085 => "Parameter %1 must be non-empty string.",
			2092 => "The Proxy class does not implement deleteProperty. It must be overridden by a subclass.",
			2095 => "%1 was unable to invoke callback %2.",
			2098 => "The loading object is not a .swf file, you cannot request SWF properties from it.",
			2099 => "The loading object is not sufficiently loaded to provide this information.",
			2109 => "Frame label %1 not found in scene %2.",
			2134 => "Cannot create SharedObject.",
			2143 => "AccessibilityImplementation.get_accRole() must be overridden from its default.",
			2144 => "AccessibilityImplementation.get_accState() must be overridden from its default.",
			2182 => "Invalid fieldOfView value.  The value must be greater than 0 and less than 180.",
			2186 => "Invalid focalLength %1.",
			2194 => "Parameter %1 cannot be a Loader.",
			2195 => "Error thrown as Loader called %1.",
			2196 => "Parameter %1 must be an Object with only String values.",
			3003 => "File or directory does not exist.",
			3007 => "Not a directory.",
			3010 => "Directory is not empty.",
			3200 => "Cannot perform operation on closed window.",
			3206 => "Caller %1 cannot set LoaderInfo property %2.",
			3212 => "Cannot perform operation on a NativeProcess that is not running.",
			3219 => "The NativeProcess could not be started. '%1'",
			3316 => "The value of LocalConnection.isPerUser cannot be changed because it has already been locked by a call to LocalConnection.connect, .send, or .close.",
			3732 => "Worker.terminate is only available for background workers.",
			3735 => "This API cannot accept shared ByteArrays.",
			3738 => "MessageChannel is closed.",
			3783 => "A Stage object cannot be added as the child of another object."
		];
		for (id in texts.keys())
		{
			Assert.equals("Error #" + id + ": " + texts.get(id), Error.getErrorMessage(id));
		}

		// a number that no error has
		Assert.equals("Error #0", Error.getErrorMessage(0));
		Assert.equals("Error #-1", Error.getErrorMessage(-1));
		Assert.equals("Error #9999", Error.getErrorMessage(9999));
	}

	private static function thrown(f:Void->Void):Error
	{
		try
		{
			f();
		}
		catch (error:Error)
		{
			return error;
		}
		return null;
	}

	public function test_throwError()
	{
		var error = thrown(function() Error.throwError(TypeError, 1034, "a", "b"));
		Assert.isOfType(error, TypeError);
		Assert.equals(1034, error.errorID);
		Assert.equals("Error #1034: Type Coercion failed: cannot convert a to b.", error.message);

		// other classes, and values that are no Strings
		error = thrown(function() Error.throwError(RangeError, 1125, 5, 3));
		Assert.isOfType(error, RangeError);
		Assert.equals("Error #1125: The index 5 is out of range 3.", error.message);
		error = thrown(function() Error.throwError(Error, 1009));
		Assert.equals(1009, error.errorID);
		Assert.equals("Error #1009: Cannot access a property or method of a null object reference.", error.message);
		error = thrown(function() Error.throwError(IOError, 9999, "a"));
		Assert.isOfType(error, IOError);
		Assert.equals("Error #9999", error.message);

		// more than there are places for, and one that looks like a place
		error = thrown(function() Error.throwError(Error, 2007, "a", "b", "c"));
		Assert.equals("Error #2007: Parameter a must be non-null.", error.message);
		error = thrown(function() Error.throwError(Error, 1034, "%2", "b"));
		Assert.equals("Error #1034: Type Coercion failed: cannot convert %2 to b.", error.message);
	}

	#if !flash
	// Haxe passes null for what is missing on AIR
	public function test_throwError_missing()
	{
		var error = thrown(function() Error.throwError(TypeError, 1034, "a"));
		Assert.equals("Error #1034: Type Coercion failed: cannot convert a to .", error.message);
		error = thrown(function() Error.throwError(TypeError, 1034));
		Assert.equals("Error #1034: Type Coercion failed: cannot convert  to .", error.message);
		#if (haxe_ver >= 4.2)
		error = thrown(function() Error.throwError(TypeError, 1034, null, "b"));
		Assert.equals("Error #1034: Type Coercion failed: cannot convert null to b.", error.message);
		#end
	}
	#end

	public function test_throwError_noClass()
	{
		var error = thrown(function() Error.throwError(null, 1009));
		Assert.isOfType(error, TypeError);
		Assert.equals(1007, error.errorID);
		Assert.equals("Error #1007: Instantiation attempted on a non-constructor.", error.message);
	}

	public function test_message()
	{
		// TODO: Confirm functionality

		var error = new Error();
		var exists = error.message;

		Assert.notNull(exists);
	}

	public function test_name()
	{
		// TODO: Confirm functionality

		var error = new Error();
		var exists = error.name;

		Assert.notNull(exists);
	}

	public function test_new_()
	{
		// TODO: Confirm functionality

		var error = new Error();

		Assert.notNull(error);
	}

	public function test_getStackTrace()
	{
		// TODO: Confirm functionality

		var error = new Error();
		var exists = error.getStackTrace;

		Assert.notNull(exists);
	}

	public function test_toString()
	{
		// as in Flash: the name, then the message if there is one (Std.string calls toString)
		Assert.equals("Error: boom", Std.string(new Error("boom")));
		Assert.equals("Error: boom", Std.string(new Error("boom", 42)));
		Assert.equals("Error", Std.string(new Error()));

		var named = new Error("Required HUD bake failed");
		named.name = "HudFatalError";
		Assert.equals("HudFatalError: Required HUD bake failed", Std.string(named));
	}

	public function test_getStackTraceStartsWithError()
	{
		// as in Flash's debugger, the first line is the error itself: a build without a stack still tells what it was
		var error = new Error("boom");
		Assert.equals("Error: boom", error.getStackTrace().split("\n")[0]);
	}
}
