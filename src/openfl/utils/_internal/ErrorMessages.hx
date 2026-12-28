package openfl.utils._internal;

/**
	The texts of the Flash runtimes' errors, by number, without the "Error
	#1000: " before them. `%1`, `%2` and so on are the places of what an error
	is about.

	These are the errors that OpenFL throws itself, as AIR 32 words them. The
	Flash runtimes have hundreds more, which no OpenFL program meets.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class ErrorMessages
{
	public static function get(id:Int):String
	{
		return switch (id)
		{
			case 1000: "The system is out of memory.";
			case 1002: "Number.toPrecision has a range of 1 to 21. Number.toFixed and Number.toExponential have a range of 0 to 20. Specified value is not within expected range.";
			case 1006: "%1 is not a function.";
			case 1007: "Instantiation attempted on a non-constructor.";
			case 1009: "Cannot access a property or method of a null object reference.";
			case 1015: "Method %1 cannot set default xml namespace";
			case 1023: "Stack overflow occurred.";
			case 1024: "Stack underflow occurred.";
			case 1034: "Type Coercion failed: cannot convert %1 to %2.";
			case 1069: "Property %1 not found on %2 and there is no default value.";
			case 1077: "Illegal read of write-only property %1 on %2.";
			case 1086: "The %1 method only works on lists containing one item.";
			case 1087: "Assignment to indexed XML is not allowed.";
			case 1088: "The markup in the document following the root element must be well-formed.";
			case 1089: "Assignment to lists with more than one item is not supported.";
			case 1118: "Illegal cyclical loop between nodes.";
			case 1125: "The index %1 is out of range %2.";
			case 1126: "Cannot change the length of a fixed Vector.";
			case 1129: "Cyclic structure cannot be converted to JSON string.";
			case 1131: "Replacer argument to JSON stringifier must be an array or a two parameter function.";
			case 1132: "Invalid JSON parse input.";
			case 1502: "A script has executed for longer than the default timeout period of 15 seconds.";
			case 1504: "End of file.";
			case 1506: "The specified range is invalid.";
			case 1508: "The value specified for argument %1 is invalid.";
			case 1511: "Worker is already started.";
			case 1514: "unlock() with no preceding matching lock().";
			case 1515: "Invalid condition timeout value: %1.";
			case 1516: "Condition cannot notify if associated mutex is not owned.";
			case 1517: "Condition cannot notifyAll if associated mutex is not owned.";
			case 1518: "Condition cannot wait if associated mutex is not owned.";
			case 1519: "Condition cannot be initialized.";
			case 1520: "Mutex cannot be initialized.";
			case 2002: "Operation attempted on invalid socket.";
			case 2003: "Invalid socket port number specified.";
			case 2004: "One of the parameters is invalid.";
			case 2005: "Parameter %1 is of the incorrect type. Should be type %2.";
			case 2006: "The supplied index is out of bounds.";
			case 2007: "Parameter %1 must be non-null.";
			case 2008: "Parameter %1 must be one of the accepted values.";
			case 2012: "%1 class cannot be instantiated.";
			case 2015: "Invalid BitmapData.";
			case 2024: "An object cannot be added as a child of itself.";
			case 2030: "End of file was encountered.";
			case 2037: "Functions called in incorrect sequence, or earlier call was unsuccessful.";
			case 2047: "Security sandbox violation: %1: %2 cannot access %3.";
			case 2052: "Only String arguments are permitted for allowDomain and allowInsecureDomain.";
			case 2058: "There was an error decompressing the data.";
			case 2069: "The Loader class does not implement this method.";
			case 2071: "The Stage class does not implement this property or method.";
			case 2082: "Connect failed because the object is already connected.";
			case 2083: "Close failed because the object is not connected.";
			case 2084: "The AMF encoding of the arguments cannot exceed 40K.";
			case 2085: "Parameter %1 must be non-empty string.";
			case 2092: "The Proxy class does not implement deleteProperty. It must be overridden by a subclass.";
			case 2095: "%1 was unable to invoke callback %2.";
			case 2098: "The loading object is not a .swf file, you cannot request SWF properties from it.";
			case 2099: "The loading object is not sufficiently loaded to provide this information.";
			case 2102: "The before XMLNode parameter must be a child of the caller.";
			case 2103: "XML recursion failure: new child would create infinite loop.";
			case 2109: "Frame label %1 not found in scene %2.";
			case 2134: "Cannot create SharedObject.";
			case 2143: "AccessibilityImplementation.get_accRole() must be overridden from its default.";
			case 2144: "AccessibilityImplementation.get_accState() must be overridden from its default.";
			case 2182: "Invalid fieldOfView value.  The value must be greater than 0 and less than 180.";
			case 2186: "Invalid focalLength %1.";
			case 2194: "Parameter %1 cannot be a Loader.";
			case 2195: "Error thrown as Loader called %1.";
			case 2196: "Parameter %1 must be an Object with only String values.";
			case 3003: "File or directory does not exist.";
			case 3007: "Not a directory.";
			case 3010: "Directory is not empty.";
			case 3101: "Database connection is already open.";
			case 3102: "Name argument specified was invalid. It must not be null or empty.";
			case 3103: "Operation cannot be performed while there is an open transaction on this connection.";
			case 3104: "A SQLConnection must be open to perform this operation.";
			case 3105: "Operation is only allowed if a connection has an open transaction.";
			case 3106: "Property cannot be changed while SQLStatement.executing is true.";
			case 3107: "%1 may not be called unless SQLResult.complete is false.";
			case 3108: "Operation is not permitted when the SQLStatement.text property is not set.";
			case 3109: "Operation is not permitted when the SQLStatement.sqlConnection property is not set.";
			case 3110: "Operation cannot be performed while SQLStatement.executing is true.";
			case 3111: "An invalid schema type was specified.";
			case 3112: "An invalid transaction lock type was specified.";
			case 3113: "Reference specified is not of type File.";
			case 3114: "An invalid open mode was specified.";
			case 3115: "SQL Error.";
			case 3118: "Operation aborted.";
			case 3119: "Database file is currently locked.";
			case 3120: "Table is locked.";
			case 3121: "Out of memory.";
			case 3122: "Attempt to write a readonly database.";
			case 3123: "Database disk image is malformed.";
			case 3124: "Insertion failed because database is full.";
			case 3125: "Unable to open the database file.";
			case 3128: "Disk I/O error occurred.";
			case 3130: "Too much data for one row of a table.";
			case 3131: "Abort due to constraint violation.";
			case 3132: "Data type mismatch.";
			case 3133: "An internal error occurred.";
			case 3134: "Feature not supported on this operating system.";
			case 3137: "An index specified for a parameter was out of range.";
			case 3138: "File opened is not a database file.";
			case 3139: "The page size specified was not valid for this operation.";
			case 3140: "The encryption key size specified was not valid for this operation. Keys must be exactly 16 bytes in length";
			case 3141: "The requested database configuration is not supported.";
			case 3143: "Unencrypted databases may not be reencrypted.";
			case 3200: "Cannot perform operation on closed window.";
			case 3206: "Caller %1 cannot set LoaderInfo property %2.";
			case 3212: "Cannot perform operation on a NativeProcess that is not running.";
			case 3219: "The NativeProcess could not be started. '%1'";
			case 3225: "Cannot send data to a location when connected.";
			case 3316: "The value of LocalConnection.isPerUser cannot be changed because it has already been locked by a call to LocalConnection.connect, .send, or .close.";
			case 3732: "Worker.terminate is only available for background workers.";
			case 3735: "This API cannot accept shared ByteArrays.";
			case 3738: "MessageChannel is closed.";
			case 3783: "A Stage object cannot be added as the child of another object.";
			default: null;
		}
	}
}
