package openfl.utils;

import haxe.Int64;
import haxe.io.Bytes;
import haxe.io.BytesData;
import haxe.io.FPHelper;
import haxe.Json;
import haxe.Serializer;
import haxe.Unserializer;
import openfl.errors.EOFError;
import openfl.errors.Error;
import openfl.errors.IOError;
import openfl.errors.MemoryError;
import openfl.errors.RangeError;
import openfl.errors.TypeError;
import openfl.net.ObjectEncoding;
#if !flash
import openfl.system.ApplicationDomain;
import openfl.utils._internal.AMFReader;
import openfl.utils._internal.AMFWriter;
import openfl.utils._internal.CharacterSet;
#end
#if lime
import lime.system.System;
import lime.utils.ArrayBuffer;
import lime.utils.BytePointer;
import lime.utils.Bytes as LimeBytes;
import lime.utils.DataPointer;
import lime.utils.Int8Array;
#end
#if target.threaded
import sys.thread.Mutex;
#end

/**
	The ByteArray class provides methods and properties to optimize reading,
	writing, and working with binary data.

	_Note:_ The ByteArray class is for advanced developers who need to
	access data on the byte level.

	In-memory data is a packed array (the most compact representation for
	the data type) of bytes, but an instance of the ByteArray class can be
	manipulated with the standard `[]`(array access) operators. It
	also can be read and written to as an in-memory file, using methods similar
	to those in the URLStream and Socket classes.

	On the Flash and AIR targets, the ByteArray type is a real class, but on
	other platforms, ByteArray is a Haxe abstract over a hidden `ByteArrayData`
	type. To check if an object is a ByteArray at runtime, import the ByteArray
	type, then compare with ByteArrayData, such as `Std.is (ba, ByteArrayData)`.

	In addition, all platforms support zlib compression and decompression, as
	well as additional formats for object serialization.

	Possible uses of the ByteArray class include the following:

	* Creating a custom protocol to connect to a server.
	* Writing your own URLEncoder/URLDecoder.
	* Writing your own AMF/Remoting packet.
	* Optimizing the size of your data by using data types.
	* Working with binary data loaded from a local file.
	* Supporting new binary file formats.

	@see [Working with byte arrays](https://books.openfl.org/openfl-developers-guide/working-with-byte-arrays/)
	@see [Reading and writing a byte array](https://books.openfl.org/openfl-developers-guide/working-with-byte-arrays/reading-and-writing-a-byte-array.html)
**/
@:access(haxe.io.Bytes)
@:access(openfl.system.ApplicationDomain)
@:access(openfl.utils.ByteArrayData)
// TODO: Remove if bug that breaks `byteArray.endian = BIG_ENDIAN` is fixed
#if !openfl_doc_gen
@:forward(endian, objectEncoding)
#end
@:transitive
abstract ByteArray(ByteArrayData) from ByteArrayData to ByteArrayData
{
	/**
		Denotes the default endianness for the ByteArray class to use for a
		new ByteArray instance. When you create a new ByteArray instance, the
		endian value on that instance starts with the value of
		`defaultEndian`. The `defaultEndian`
		property is initialized to the default system endianness. This will
		most likely be `Endian.LITTLE_ENDIAN` on the majority platforms
		except for the Flash runtime.

		On Flash and AIR targets, this property cannot be changed and will
		always be set to `Endian.BIG_ENDIAN`.
	**/
	public static var defaultEndian(get, set):Endian;

	/**
		Denotes the default object encoding for the ByteArray class to use for a
		new ByteArray instance. When you create a new ByteArray instance, the
		encoding on that instance starts with the value of
		`defaultObjectEncoding`. The `defaultObjectEncoding`
		property is initialized to `ObjectEncoding.DEFAULT`. This value varies
		between platforms.

		When an object is written to or read from binary data, the
		`objectEncoding` value is used to determine whether the
		Haxe Serialization Format, JSON, AMF0, or AMF3
		format should be used. The value is a constant from the ObjectEncoding
		class.
	**/
	public static var defaultObjectEncoding(get, set):ObjectEncoding;

	#if lime
	@:noCompletion private static var __bytePointer = new BytePointer();
	#end

	/**
		The number of bytes of data available for reading from the current
		position in the byte array to the end of the array.

		Use the `bytesAvailable` property in conjunction with the
		read methods each time you access a ByteArray object to ensure that you
		are reading valid data.
	**/
	public var bytesAvailable(get, never):UInt;

	#if openfl_doc_gen
	/**
		Changes or reads the byte order for the data; either
		`Endian.BIG_ENDIAN` or `Endian.LITTLE_ENDIAN`.
	**/
	public var endian(get, set):Endian;
	#end

	/**
		The length of the ByteArray object, in bytes.

		If the length is set to a value that is larger than the current length,
		the right side of the byte array is filled with zeros.

		If the length is set to a value that is smaller than the current
		length, the byte array is truncated.
	**/
	public var length(get, set):UInt;

	#if openfl_doc_gen
	/**
		* Used to determine whether the Haxe Serialization Format, JSON, AMF0,
		* or AMF3 format should be used when writing to, or reading from, a
		* ByteArray instance. The value is a constant from the ObjectEncoding class.

		* On the Flash and AIR targets, support for Action Message Format (AMF) object
		* serialization is included in the Flash runtime. For other targets, AMF
		* serialization is supported if your project using built using the optional
		* "format" library, such as `<haxelib name="format" />` in a project.xml file.
		*
		* Additional OpenFL targets support reading and writing of objects using
		* Haxe Serialization Format (HXSF) and JavaScript Object Notation (JSON). These
		* targets use HXSF by default.
		*
		* Since these additional object serialization formats are not internal to the
		* Flash runtime, they are not supported by the `readObject` or `writeObject`
		* functions on the Flash or AIR targets, but through `haxe.Serializer`,
		* `haxe.Unserializer` or `haxe.JSON` if needed.
	**/
	public var objectEncoding(get, set):ObjectEncoding;
	#end

	/**
		Moves, or returns the current position, in bytes, of the file pointer into
		the ByteArray object. This is the point at which the next call to a read
		method starts reading or a write method starts writing.
	**/
	public var position(get, set):UInt;

	/**
		Whether other workers share the bytes of this ByteArray, instead of
		getting a copy, when it is sent to them with a MessageChannel object or
		as a shared property. It is `false` for a new ByteArray, and stays
		`true` once it has been set to `true`.

		_OpenFL target support:_ Only the Flash and AIR targets have other
		workers (see `openfl.system.Worker`). On other targets the value makes
		no difference.
	**/
	public var shareable(get, set):Bool;

	/**
		Creates a ByteArray instance representing a packed array of bytes, so that
		you can use the methods and properties in this class to optimize your data
		storage and stream.
	**/
	public inline function new(length:Int = 0):Void
	{
		#if (display || flash)
		this = new ByteArrayData();
		this.length = length;
		#else
		this = new ByteArrayData(length);
		#end
	}

	/**
		Replaces the 32-bit integer at a position of the byte array, if it has
		the value that is expected, in a single step: when several threads call
		this method, none of them can change the integer between another one's
		look at it and its change.

		The integer is read and written as little endian, whatever the `endian`
		property says. The `position` property does not change.

		@param byteIndex     The position of the integer, which must be a
							 multiple of 4.
		@param expectedValue The value that the integer must have to be
							 replaced.
		@param newValue      The value to replace it with.
		@return The value that the integer had before. It was replaced if this
				is `expectedValue`.
		@throws RangeError The position is not a multiple of 4, or the byte
						   array has no 4 bytes there.
	**/
	public inline function atomicCompareAndSwapIntAt(byteIndex:Int, expectedValue:Int, newValue:Int):Int
	{
		return this.atomicCompareAndSwapIntAt(byteIndex, expectedValue, newValue);
	}

	/**
		Changes the length of the byte array, if it has the length that is
		expected, in a single step: when several threads call this method, none
		of them can change the length between another one's look at it and its
		change.

		The change has the same effect as setting the `length` property.

		@param expectedLength The length that the byte array must have to be
							  changed.
		@param newLength      The length to give it.
		@return The length that the byte array had before. It was changed if
				this is `expectedLength`.
		@throws Error       The new length is less than
							`ApplicationDomain.MIN_DOMAIN_MEMORY_LENGTH`, and
							the byte array is domain memory.
		@throws MemoryError The new length is negative.
	**/
	public inline function atomicCompareAndSwapLength(expectedLength:Int, newLength:Int):Int
	{
		return this.atomicCompareAndSwapLength(expectedLength, newLength);
	}

	/**
		Clears the contents of the byte array and resets the `length`
		and `position` properties to 0. Calling this method explicitly
		frees up the memory used by the ByteArray instance.

	**/
	public inline function clear():Void
	{
		this.clear();
	}

	/**
		Compresses the byte array. The entire byte array is compressed. For
		content running in Adobe AIR, you can specify a compression algorithm by
		passing a value  (defined in the CompressionAlgorithm class) as the
		`algorithm` parameter. Flash Player supports only the default
		algorithm, zlib.

		After the call, the `length` property of the ByteArray is
		set to the new length. The `position` property is set to the
		end of the byte array.

		The zlib compressed data format is described at
		[http://www.ietf.org/rfc/rfc1950.txt](http://www.ietf.org/rfc/rfc1950.txt).

		The deflate compression algorithm is described at
		[http://www.ietf.org/rfc/rfc1951.txt](http://www.ietf.org/rfc/rfc1951.txt).

		The deflate compression algorithm is used in several compression
		formats, such as zlib, gzip, some zip implementations, and others. When
		data is compressed using one of those compression formats, in addition to
		storing the compressed version of the original data, the compression
		format data (for example, the .zip file) includes metadata information.
		Some examples of the types of metadata included in various file formats
		are file name, file modification date/time, original file size, optional
		comments, checksum data, and more.

		For example, when a ByteArray is compressed using the zlib algorithm,
		the resulting ByteArray is structured in a specific format. Certain bytes
		contain metadata about the compressed data, while other bytes contain the
		actual compressed version of the original ByteArray data. As defined by
		the zlib compressed data format specification, those bytes (that is, the
		portion containing the compressed version of the original data) are
		compressed using the deflate algorithm. Consequently those bytes are
		identical to the result of calling
		`compress(CompressionAlgorithm.DEFLATE)` on the original ByteArray.
		However, the result from `compress(CompressionAlgorithm.ZLIB)` includes
		the extra metadata, while the `compress(CompressionAlgorithm.DEFLATE)`
		result includes only the compressed version of the original ByteArray
		data and nothing else.

		In order to use the deflate format to compress a ByteArray instance's
		data in a specific format such as gzip or zip, you cannot simply call
		`compress(CompressionAlgorithm.DEFLATE)`. You must create a
		ByteArray structured according to the compression format's specification,
		including the appropriate metadata as well as the compressed data obtained
		using the deflate format. Likewise, in order to decode data compressed in
		a format such as gzip or zip, you can't simply call
		`uncompress(CompressionAlgorithm.DEFLATE)` on that data. First,
		you must separate the metadata from the compressed data, and you can then
		use the deflate format to decompress the compressed data.

	**/
	public inline function compress(algorithm:CompressionAlgorithm = null):Void
	{
		#if flash
		return (algorithm == null) ? this.compress() : this.compress(algorithm);
		#else
		return this.compress(algorithm);
		#end
	}

	/**
		Compresses the byte array using the deflate compression algorithm. The
		entire byte array is compressed.

		After the call, the `length` property of the ByteArray is
		set to the new length. The `position` property is set to the
		end of the byte array.

		The deflate compression algorithm is described at
		[http://www.ietf.org/rfc/rfc1951.txt](http://www.ietf.org/rfc/rfc1951.txt).

		In order to use the deflate format to compress a ByteArray instance's
		data in a specific format such as gzip or zip, you cannot simply call
		`deflate()`. You must create a ByteArray structured according
		to the compression format's specification, including the appropriate
		metadata as well as the compressed data obtained using the deflate format.
		Likewise, in order to decode data compressed in a format such as gzip or
		zip, you can't simply call `inflate()` on that data. First, you
		must separate the metadata from the compressed data, and you can then use
		the deflate format to decompress the compressed data.

	**/
	public inline function deflate():Void
	{
		this.deflate();
	}

	#if lime
	/**
		Converts an ArrayBuffer into a ByteArray.

		@param	buffer	An ArrayBuffer instance
		@returns	A new ByteArray
	**/
	@:from public static function fromArrayBuffer(buffer:ArrayBuffer):ByteArray
	{
		if (buffer == null) return null;

		#if display
		return null;
		#elseif js
		return ByteArrayData.fromBytes(Bytes.ofData(buffer));
		#elseif flash
		return (buffer : Bytes).getData();
		#else
		return ByteArrayData.fromBytes((buffer : Bytes));
		#end
	}
	#end

	/**
		Converts a Bytes object into a ByteArray.

		@param	buffer	A Bytes instance
		@returns	A new ByteArray
	**/
	@:from public static function fromBytes(bytes:Bytes):ByteArray
	{
		if (bytes == null) return null;

		#if display
		return null;
		#else
		if ((bytes is ByteArrayData))
		{
			return cast bytes;
		}
		else
		{
			#if flash
			return bytes.getData();
			#else
			return ByteArrayData.fromBytes(bytes);
			#end
		}
		#end
	}

	/**
		Converts a BytesData object into a ByteArray.

		@param	buffer	A BytesData instance
		@returns	A new ByteArray
	**/
	@:from @:noCompletion public static function fromBytesData(bytesData:BytesData):ByteArray
	{
		if (bytesData == null) return null;

		#if display
		return null;
		#elseif flash
		return bytesData;
		#else
		return ByteArrayData.fromBytes(Bytes.ofData(bytesData));
		#end
	}

	/**
		Creates a new ByteArray from a file path synchronously. This means that the
		ByteArray will be returned immediately (if supported).

		HTML5 and Flash do not support loading files synchronously, so these targets
		always return `null`.

		In order to load files from a remote web address, use the `loadFromFile` method,
		which supports asynchronous loading.

		@param	path	A local file path
		@returns	A new ByteArray if successful, or `null` if unsuccessful
	**/
	public static function fromFile(path:String):ByteArray
	{
		#if lime
		return LimeBytes.fromFile(path);
		#else
		return null;
		#end
	}

	#if lime
	/**
		Converts a Lime Bytes object into a ByteArray.

		@param	buffer	A Lime Bytes instance
		@returns	A new ByteArray
	**/
	@:from @:noCompletion public static function fromLimeBytes(bytes:LimeBytes):ByteArray
	{
		return fromBytes(bytes);
	}
	#end

	@:arrayAccess @:noCompletion private inline function get(index:Int):Int
	{
		#if display
		return 0;
		#elseif flash
		return this[index];
		#else
		return this.get(index);
		#end
	}

	/**
		Decompresses the byte array using the deflate compression algorithm. The
		byte array must have been compressed using the same algorithm.

		After the call, the `length` property of the ByteArray is
		set to the new length. The `position` property is set to 0.

		The deflate compression algorithm is described at
		[http://www.ietf.org/rfc/rfc1951.txt](http://www.ietf.org/rfc/rfc1951.txt).

		In order to decode data compressed in a format that uses the deflate
		compression algorithm, such as data in gzip or zip format, it will not
		work to simply call `inflate()` on a ByteArray containing the
		compression formation data. First, you must separate the metadata that is
		included as part of the compressed data format from the actual compressed
		data. For more information, see the `compress()` method
		description.

		@throws IOError The data is not valid compressed data; it was not
						compressed with the same compression algorithm used to
						compress.
	**/
	public inline function inflate():Void
	{
		this.inflate();
	}

	/**
		Creates a new ByteArray from haxe.io.Bytes. Progress, completion and error
		callbacks will be dispatched using callbacks attached to a returned Future
		object.

		@param	bytes	A haxe.io.Bytes instance
		@returns	A Future ByteArray
	**/
	public static function loadFromBytes(bytes:Bytes):Future<ByteArray>
	{
		#if lime
		return LimeBytes.loadFromBytes(bytes).then(function(limeBytes:LimeBytes)
		{
			var byteArray:ByteArray = limeBytes;
			return Future.withValue(byteArray);
		});
		#else
		return cast Future.withError("Cannot load ByteArray from bytes");
		#end
	}

	/**
		Creates a new ByteArray from a file path or web address asynchronously. The file
		load will occur in the background.
		Progress, completion and error callbacks will be dispatched in the current
		thread using callbacks attached to a returned Future object.

		@param	path	A local file path or web address
		@returns	A Future ByteArray
	**/
	public static function loadFromFile(path:String):Future<ByteArray>
	{
		#if lime
		return LimeBytes.loadFromFile(path).then(function(limeBytes:LimeBytes)
		{
			var byteArray:ByteArray = limeBytes;
			return Future.withValue(byteArray);
		});
		#else
		return cast Future.withError("Cannot load ByteArray from file");
		#end
	}

	/**
		Reads a Boolean value from the byte stream. A single byte is read, and
		`true` is returned if the byte is nonzero, `false`
		otherwise.

		@return Returns `true` if the byte is nonzero,
				`false` otherwise.
		@throws EOFError There is not sufficient data available to read.

		@see [Reading and writing a byte array](https://books.openfl.org/openfl-developers-guide/working-with-byte-arrays/reading-and-writing-a-byte-array.html)
	**/
	public inline function readBoolean():Bool
	{
		return this.readBoolean();
	}

	/**
		Reads a signed byte from the byte stream.

		The returned value is in the range -128 to 127.

		@return An integer between -128 and 127.
		@throws EOFError There is not sufficient data available to read.

		@see [Reading and writing a byte array](https://books.openfl.org/openfl-developers-guide/working-with-byte-arrays/reading-and-writing-a-byte-array.html)
	**/
	public inline function readByte():Int
	{
		return this.readByte();
	}

	/**
		Reads the number of data bytes, specified by the `length`
		parameter, from the byte stream. The bytes are read into the ByteArray
		object specified by the `bytes` parameter, and the bytes are
		written into the destination ByteArray starting at the position specified
		by `offset`.

		@param bytes  The ByteArray object to read data into.
		@param offset The offset (position) in `bytes` at which the
					  read data should be written.
		@param length The number of bytes to read. The default value of 0 causes
					  all available data to be read.
		@throws EOFError   There is not sufficient data available to read.
		@throws RangeError The value of the supplied offset and length, combined,
						   is greater than the maximum for a uint.

		@see [Reading and writing a byte array](https://books.openfl.org/openfl-developers-guide/working-with-byte-arrays/reading-and-writing-a-byte-array.html)
	**/
	public inline function readBytes(bytes:ByteArray, offset:UInt = 0, length:UInt = 0):Void
	{
		this.readBytes(bytes, offset, length);
	}

	/**
		Reads an IEEE 754 double-precision(64-bit) floating-point number from the
		byte stream.

		@return A double-precision(64-bit) floating-point number.
		@throws EOFError There is not sufficient data available to read.

		@see [Reading and writing a byte array](https://books.openfl.org/openfl-developers-guide/working-with-byte-arrays/reading-and-writing-a-byte-array.html)
	**/
	public inline function readDouble():Float
	{
		return this.readDouble();
	}

	/**
		Reads an IEEE 754 single-precision(32-bit) floating-point number from the
		byte stream.

		@return A single-precision(32-bit) floating-point number.
		@throws EOFError There is not sufficient data available to read.

		@see [Reading and writing a byte array](https://books.openfl.org/openfl-developers-guide/working-with-byte-arrays/reading-and-writing-a-byte-array.html)
	**/
	public inline function readFloat():Float
	{
		return this.readFloat();
	}

	/**
		Reads a signed 32-bit integer from the byte stream.

		The returned value is in the range -2147483648 to 2147483647.

		@return A 32-bit signed integer between -2147483648 and 2147483647.
		@throws EOFError There is not sufficient data available to read.

		@see [Reading and writing a byte array](https://books.openfl.org/openfl-developers-guide/working-with-byte-arrays/reading-and-writing-a-byte-array.html)
	**/
	public inline function readInt():Int
	{
		return this.readInt();
	}

	/**
		Reads a signed 64-bit integer from the byte stream.
		The returned value is in the range −9223372036854775808 to 9223372036854775807.
		@return A 64-bit signed integer between −9223372036854775808 to 9223372036854775807.
		@throws EOFError There is not sufficient data available to read.
	**/
	public inline function readInt64():Int64
	{
		return this.readInt64();
	}

	/**
		Reads a multibyte string of specified length from the byte stream using
		the specified character set.

		As in Flash, the string ends at the first zero, but all the bytes are read.

		_OpenFL target support:_ Except when targeting Flash or AIR, OpenFL knows
		US-ASCII, UTF-8, UTF-16 (`"unicode"` and `"unicodeFFFE"`), the single byte
		character sets of Windows, ISO 8859, KOI8, DOS and the Macintosh, and
		`"shift_jis"`, `"euc-jp"`, `"gb2312"`, `"big5"`, `"euc-kr"` and
		`"ks_c_5601-1987"`. HTML5 can also read the others that the browser knows.

		@param length  The number of bytes from the byte stream to read.
		@param charSet The string denoting the character set to use to interpret
					   the bytes. Possible character set strings include
					   `"shift-jis"`, `"cn-gb"`,
					   `"iso-8859-1"`, and others. For a complete list,
					   see <a href="../../charset-codes.html">Supported Character
					   Sets</a>.

					   **Note:** If the value for the `charSet`
					   parameter is not recognized by the current system, the
					   application uses the system's default code page as the
					   character set. For example, a value for the
					   `charSet` parameter, as in
					   `myTest.readMultiByte(22, "iso-8859-01")` that
					   uses `01` instead of `1` might work
					   on your development system, but not on another system. On
					   the other system, the application will use the system's
					   default code page.
		@return UTF-8 encoded string.
		@throws EOFError There is not sufficient data available to read.

		@see [Reading and writing a byte array](https://books.openfl.org/openfl-developers-guide/working-with-byte-arrays/reading-and-writing-a-byte-array.html)
	**/
	public inline function readMultiByte(length:UInt, charSet:String):String
	{
		return this.readMultiByte(length, charSet);
	}

	/**
		Reads an object from the byte array, encoded in AMF serialized format.

		@return The deserialized object.
		@throws EOFError There is not sufficient data available to read.

		@see [Reading and writing a byte array](https://books.openfl.org/openfl-developers-guide/working-with-byte-arrays/reading-and-writing-a-byte-array.html)
	**/
	public inline function readObject():Dynamic
	{
		return this.readObject();
	}

	/**
		Reads a signed 16-bit integer from the byte stream.

		The returned value is in the range -32768 to 32767.

		@return A 16-bit signed integer between -32768 and 32767.
		@throws EOFError There is not sufficient data available to read.

		@see [Reading and writing a byte array](https://books.openfl.org/openfl-developers-guide/working-with-byte-arrays/reading-and-writing-a-byte-array.html)
	**/
	public inline function readShort():Int
	{
		return this.readShort();
	}

	/**
		Reads a UTF-8 string from the byte stream. The string is assumed to be
		prefixed with an unsigned short indicating the length in bytes.

		@return UTF-8 encoded string.
		@throws EOFError There is not sufficient data available to read.

		@see [Reading and writing a byte array](https://books.openfl.org/openfl-developers-guide/working-with-byte-arrays/reading-and-writing-a-byte-array.html)
	**/
	public inline function readUTF():String
	{
		return this.readUTF();
	}

	/**
		Reads a sequence of UTF-8 bytes specified by the `length`
		parameter from the byte stream and returns a string.

		@param length An unsigned short indicating the length of the UTF-8 bytes.
		@return A string composed of the UTF-8 bytes of the specified length.
		@throws EOFError There is not sufficient data available to read.

		@see [Reading and writing a byte array](https://books.openfl.org/openfl-developers-guide/working-with-byte-arrays/reading-and-writing-a-byte-array.html)
	**/
	public inline function readUTFBytes(length:UInt):String
	{
		return this.readUTFBytes(length);
	}

	/**
		Reads an unsigned byte from the byte stream.

		The returned value is in the range 0 to 255.

		@return A 32-bit unsigned integer between 0 and 255.
		@throws EOFError There is not sufficient data available to read.

		@see [Reading and writing a byte array](https://books.openfl.org/openfl-developers-guide/working-with-byte-arrays/reading-and-writing-a-byte-array.html)
	**/
	public inline function readUnsignedByte():UInt
	{
		return this.readUnsignedByte();
	}

	/**
		Reads an unsigned 32-bit integer from the byte stream.

		The returned value is in the range 0 to 4294967295.

		@return A 32-bit unsigned integer between 0 and 4294967295.
		@throws EOFError There is not sufficient data available to read.

		@see [Reading and writing a byte array](https://books.openfl.org/openfl-developers-guide/working-with-byte-arrays/reading-and-writing-a-byte-array.html)
	**/
	public inline function readUnsignedInt():UInt
	{
		return this.readUnsignedInt();
	}

	/**
		Reads an unsigned 16-bit integer from the byte stream.

		The returned value is in the range 0 to 65535.

		@return A 16-bit unsigned integer between 0 and 65535.
		@throws EOFError There is not sufficient data available to read.

		@see [Reading and writing a byte array](https://books.openfl.org/openfl-developers-guide/working-with-byte-arrays/reading-and-writing-a-byte-array.html)
	**/
	public inline function readUnsignedShort():UInt
	{
		return this.readUnsignedShort();
	}

	@:arrayAccess @:noCompletion private inline function set(index:Int, value:Int):Int
	{
		#if display
		#elseif flash
		this[index] = value;
		#else
		this.__resize(index + 1);
		this.set(index, value);
		#end
		return value;
	}

	#if lime
	/**
		Converts a ByteArray into an ArrayBuffer.

		@param	buffer	A ByteArray instance
		@returns	A new ArrayBuffer
	**/
	@:to @:noCompletion public static function toArrayBuffer(byteArray:ByteArray):ArrayBuffer
	{
		#if display
		return null;
		#elseif js
		return (byteArray : ByteArrayData).getData();
		#elseif flash
		return Bytes.ofData(byteArray);
		#else
		return (byteArray : ByteArrayData);
		#end
	}
	#end

	#if lime
	@:to @:noCompletion private static function toBytePointer(byteArray:ByteArray):BytePointer
	{
		#if !display
		__bytePointer.set(#if flash byteArray #else (byteArray : ByteArrayData) #end, byteArray.position);
		#end
		return __bytePointer;
	}
	#end

	#if lime
	#if (sys || display)
	@:to @:noCompletion private static function toDataPointer(byteArray:ByteArray):DataPointer
	{
		#if !display
		__bytePointer.set((byteArray : ByteArrayData), byteArray.position);
		#end
		return __bytePointer;
	}
	#end
	#end
	@:to @:noCompletion private static function toBytes(byteArray:ByteArray):Bytes
	{
		#if display
		return null;
		#elseif flash
		return Bytes.ofData(byteArray);
		#else
		return (byteArray : ByteArrayData);
		#end
	}

	#if !display
	@:to @:noCompletion private static function toBytesData(byteArray:ByteArray):BytesData
	{
		#if display
		return null;
		#elseif flash
		return byteArray;
		#else
		return (byteArray : ByteArrayData).getData();
		#end
	}
	#end

	#if lime
	@:to @:noCompletion private static function toLimeBytes(byteArray:ByteArray):LimeBytes
	{
		#if display
		return null;
		#elseif flash
		return Bytes.ofData(byteArray);
		#else
		return (byteArray : ByteArrayData);
		#end
	}
	#end

	/**
		Converts the byte array to a string. If the data in the array begins with
		a Unicode byte order mark, the application will honor that mark when
		converting to a string. If `System.useCodePage` is set to
		`true`, the application will treat the data in the array as
		being in the current system code page when converting.

		@return The string representation of the byte array.
	**/
	public inline function toString():String
	{
		return this.toString();
	}

	/**
		Decompresses the byte array. For content running in Adobe AIR, you can
		specify a compression algorithm by passing a value (defined in the
		CompressionAlgorithm class) as the `algorithm` parameter. The
		byte array must have been compressed using the same algorithm. Flash
		Player supports only the default algorithm, zlib.

		After the call, the `length` property of the ByteArray is
		set to the new length. The `position` property is set to 0.

		The zlib compressed data format is described at
		[http://www.ietf.org/rfc/rfc1950.txt](http://www.ietf.org/rfc/rfc1950.txt).

		The deflate compression algorithm is described at
		[http://www.ietf.org/rfc/rfc1951.txt](http://www.ietf.org/rfc/rfc1951.txt).

		In order to decode data compressed in a format that uses the deflate
		compression algorithm, such as data in gzip or zip format, it will not
		work to call `uncompress(CompressionAlgorithm.DEFLATE)` on a
		ByteArray containing the compression formation data. First, you must
		separate the metadata that is included as part of the compressed data
		format from the actual compressed data. For more information, see the
		`compress()` method description.

		@throws IOError The data is not valid compressed data; it was not
						compressed with the same compression algorithm used to
						compress.
	**/
	public inline function uncompress(algorithm:CompressionAlgorithm = null):Void
	{
		#if flash
		return (algorithm == null) ? this.uncompress() : this.uncompress(algorithm);
		#else
		return this.uncompress(algorithm);
		#end
	}

	/**
		Writes a Boolean value. A single byte is written according to the
		`value` parameter, either 1 if `true` or 0 if
		`false`.

		@param value A Boolean value determining which byte is written. If the
					 parameter is `true`, the method writes a 1; if
					 `false`, the method writes a 0.

					 @see [Reading and writing a byte array](https://books.openfl.org/openfl-developers-guide/working-with-byte-arrays/reading-and-writing-a-byte-array.html)
	**/
	public inline function writeBoolean(value:Bool):Void
	{
		this.writeBoolean(value);
	}

	/**
		Writes a byte to the byte stream.

		The low 8 bits of the parameter are used. The high 24 bits are ignored.


		@param value A 32-bit integer. The low 8 bits are written to the byte
					 stream.

		@see [Reading and writing a byte array](https://books.openfl.org/openfl-developers-guide/working-with-byte-arrays/reading-and-writing-a-byte-array.html)
	**/
	public inline function writeByte(value:Int):Void
	{
		this.writeByte(value);
	}

	/**
		Writes a sequence of `length` bytes from the specified byte
		array, `bytes`, starting `offset`(zero-based index)
		bytes into the byte stream.

		If the `length` parameter is omitted, the default length of
		0 is used; the method writes the entire buffer starting at
		`offset`. If the `offset` parameter is also omitted,
		the entire buffer is written.

		If `offset` or `length` is out of range, they are
		clamped to the beginning and end of the `bytes` array.

		@param bytes  The ByteArray object.
		@param offset A zero-based index indicating the position into the array to
					  begin writing.
		@param length An unsigned integer indicating how far into the buffer to
					  write.

		@see [Reading and writing a byte array](https://books.openfl.org/openfl-developers-guide/working-with-byte-arrays/reading-and-writing-a-byte-array.html)
	**/
	public inline function writeBytes(bytes:ByteArray, offset:UInt = 0, length:UInt = 0):Void
	{
		this.writeBytes(bytes, offset, length);
	}

	/**
		Writes an IEEE 754 double-precision(64-bit) floating-point number to the
		byte stream.

		@param value A double-precision(64-bit) floating-point number.

		@see [Reading and writing a byte array](https://books.openfl.org/openfl-developers-guide/working-with-byte-arrays/reading-and-writing-a-byte-array.html)
	**/
	public inline function writeDouble(value:Float):Void
	{
		this.writeDouble(value);
	}

	/**
		Writes an IEEE 754 single-precision(32-bit) floating-point number to the
		byte stream.

		@param value A single-precision(32-bit) floating-point number.

		@see [Reading and writing a byte array](https://books.openfl.org/openfl-developers-guide/working-with-byte-arrays/reading-and-writing-a-byte-array.html)
	**/
	public inline function writeFloat(value:Float):Void
	{
		this.writeFloat(value);
	}

	/**
		Writes a 32-bit signed integer to the byte stream.

		@param value An integer to write to the byte stream.

		@see [Reading and writing a byte array](https://books.openfl.org/openfl-developers-guide/working-with-byte-arrays/reading-and-writing-a-byte-array.html)
	**/
	public inline function writeInt(value:Int):Void
	{
		this.writeInt(value);
	}

	/**
		Writes a 64-bit signed integer to the byte stream.
		@param value An integer to write to the byte stream.
	**/
	public inline function writeInt64(value:Int64):Void
	{
		this.writeInt64(value);
	}

	/**
		Writes a multibyte string to the byte stream using the specified character
		set. A character that the character set does not have is written as one that
		looks like it, such as `e` for `é`, or as a question mark.

		As in Flash, only what is before the first zero of the string is written.

		_OpenFL target support:_ Except when targeting Flash or AIR, OpenFL knows the
		character sets that `readMultiByte()` lists. The name of any other one stands
		for the character set of the system, which is UTF-8 except on Windows.

		@param value   The string value to be written.
		@param charSet The string denoting the character set to use. Possible
					   character set strings include `"shift-jis"`,
					   `"cn-gb"`, `"iso-8859-1"`, and
					   others. For a complete list, see <a
					   href="../../charset-codes.html">Supported Character
					   Sets</a>.

		@see [Reading and writing a byte array](https://books.openfl.org/openfl-developers-guide/working-with-byte-arrays/reading-and-writing-a-byte-array.html)
	**/
	public inline function writeMultiByte(value:String, charSet:String):Void
	{
		this.writeMultiByte(value, charSet);
	}

	/**
		Writes an object into the byte array in AMF serialized format.

		@param object The object to serialize.

		@see [Reading and writing a byte array](https://books.openfl.org/openfl-developers-guide/working-with-byte-arrays/reading-and-writing-a-byte-array.html)
	**/
	public inline function writeObject(object:Dynamic):Void
	{
		this.writeObject(object);
	}

	/**
		Writes a 16-bit integer to the byte stream. The low 16 bits of the
		parameter are used. The high 16 bits are ignored.

		@param value 32-bit integer, whose low 16 bits are written to the byte
					 stream.

		@see [Reading and writing a byte array](https://books.openfl.org/openfl-developers-guide/working-with-byte-arrays/reading-and-writing-a-byte-array.html)
	**/
	public inline function writeShort(value:Int):Void
	{
		this.writeShort(value);
	}

	/**
		Writes a UTF-8 string to the byte stream. The length of the UTF-8 string
		in bytes is written first, as a 16-bit integer, followed by the bytes
		representing the characters of the string.

		@param value The string value to be written.
		@throws RangeError If the length is larger than 65535.

		@see [Reading and writing a byte array](https://books.openfl.org/openfl-developers-guide/working-with-byte-arrays/reading-and-writing-a-byte-array.html)
	**/
	public inline function writeUTF(value:String):Void
	{
		this.writeUTF(value);
	}

	/**
		Writes a UTF-8 string to the byte stream. Similar to the
		`writeUTF()` method, but `writeUTFBytes()` does not
		prefix the string with a 16-bit length word.

		@param value The string value to be written.

		@see [Reading and writing a byte array](https://books.openfl.org/openfl-developers-guide/working-with-byte-arrays/reading-and-writing-a-byte-array.html)
	**/
	public inline function writeUTFBytes(value:String):Void
	{
		this.writeUTFBytes(value);
	}

	/**
		Writes a 32-bit unsigned integer to the byte stream.

		@param value An unsigned integer to write to the byte stream.

		@see [Reading and writing a byte array](https://books.openfl.org/openfl-developers-guide/working-with-byte-arrays/reading-and-writing-a-byte-array.html)
	**/
	public inline function writeUnsignedInt(value:UInt):Void
	{
		this.writeUnsignedInt(value);
	}

	// Get & Set Methods
	@:noCompletion private inline function get_bytesAvailable():UInt
	{
		return this.bytesAvailable;
	}

	@:noCompletion private inline static function get_defaultEndian():Endian
	{
		return ByteArrayData.defaultEndian;
	}

	@:noCompletion private inline static function set_defaultEndian(value:Endian):Endian
	{
		return ByteArrayData.defaultEndian = value;
	}

	@:noCompletion private inline static function get_defaultObjectEncoding():ObjectEncoding
	{
		return ByteArrayData.defaultObjectEncoding;
	}

	@:noCompletion private inline static function set_defaultObjectEncoding(value:ObjectEncoding):ObjectEncoding
	{
		return ByteArrayData.defaultObjectEncoding = value;
	}

	@:noCompletion private inline function get_endian():Endian
	{
		return this.endian;
	}

	@:noCompletion private inline function set_endian(value:Endian):Endian
	{
		return this.endian = value;
	}

	@:noCompletion private function get_length():UInt
	{
		#if display
		return 0;
		#elseif openfljs
		return this == null ? 0 : this.__length;
		#else
		return this == null ? 0 : this.length;
		#end
	}

	@:noCompletion private function set_length(value:Int):UInt
	{
		#if display
		#elseif flash
		this.length = value;
		#else
		if (value >= 0)
		{
			if (value < ApplicationDomain.MIN_DOMAIN_MEMORY_LENGTH && this == ApplicationDomain.__domainMemory)
			{
				// as in Flash, domain memory keeps at least its minimum length
				throw new RangeError("Error #1506: The specified range is invalid.", 1506);
			}

			// As in Flash, growing gives back the bytes that were there before the length was made shorter
			this.__resize(value);
			if (value < this.position) this.position = value;

			#if openfljs
			this.__length = value;
			#else
			this.length = value;
			#end
		}
		#end

		return value;
	}

	@:noCompletion private inline function get_objectEncoding():ObjectEncoding
	{
		return this.objectEncoding;
	}

	@:noCompletion private inline function set_objectEncoding(value:ObjectEncoding):ObjectEncoding
	{
		return this.objectEncoding = value;
	}

	@:noCompletion private inline function get_position():UInt
	{
		return this.position;
	}

	@:noCompletion private inline function set_position(value:UInt):UInt
	{
		return this.position = value;
	}

	@:noCompletion private inline function get_shareable():Bool
	{
		return this.shareable;
	}

	@:noCompletion private inline function set_shareable(value:Bool):Bool
	{
		return this.shareable = value;
	}
}

#if (!display && !flash)
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:FieldDocComment")
@:meta(JSDynamicOverride(getMethod = "get", setMethod = "set"))
@:access(openfl.system.ApplicationDomain)
@:autoBuild(lime._internal.macros.AssetsMacro.embedByteArray())
@:noCompletion @:dox(hide) class ByteArrayData extends Bytes implements IDataInput implements IDataOutput
{
	public static var defaultEndian(get, set):Endian;
	public static var defaultObjectEncoding:ObjectEncoding = ObjectEncoding.DEFAULT;
	@:noCompletion private static var __defaultEndian:Endian = null;

	public var bytesAvailable(get, never):UInt;
	public var endian(get, set):Endian;
	public var objectEncoding:ObjectEncoding;
	public var position:Int;
	public var shareable(get, set):Bool;

	#if target.threaded
	@:noCompletion private static var __atomicMutex:Mutex = new Mutex();
	#end

	@:noCompletion private var __endian:Endian;
	@:noCompletion private var __shareable:Bool;

	/**
		The number of bytes allocated. May be ~50% larger than `length`.
	**/
	@:noCompletion private var __allocated:Int;

	/**
		An alias for `length`, except guaranteed not to have side effects. This
		matters in openfljs mode, where setting `length` calls`__resize()`, but
		setting `__length` does not.
	**/
	#if openfljs
	@:noCompletion private var __length:Int;
	#else
	@:noCompletion private var __length(get, set):Int;
	#end

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped global.Object.defineProperty(ByteArrayData, "defaultEndian", {
			get: ByteArrayData.get_defaultEndian,
			set: ByteArrayData.set_defaultEndian
		});
		untyped global.Object.defineProperties(ByteArrayData.prototype, {
			"bytesAvailable": {
				get: ByteArrayData.prototype.get_bytesAvailable
			},
			"endian": {
				get: ByteArrayData.prototype.get_endian,
				set: ByteArrayData.prototype.set_endian
			},
			"length": {
				get: ByteArrayData.prototype.openfljs_get_length,
				set: ByteArrayData.prototype.openfljs_set_length
			},
			"shareable": {
				get: ByteArrayData.prototype.get_shareable,
				set: ByteArrayData.prototype.set_shareable
			}
		});
	}

	private function openfljs_get_length():Int
	{
		return __length;
	}

	private function openfljs_set_length(value:Int):Int
	{
		return (this : ByteArray).length = value;
	}
	#end

	public function new(length:Int = 0)
	{
		var bytes:Bytes = Bytes.alloc(length);

		#if sys
		if (length > 0)
		{
			bytes.fill(0, length, 0);
		}
		#end

		#if hl
		super(bytes.getData(), length);
		#elseif js
		super(bytes.b.buffer);
		#else
		super(length, bytes.getData());
		#end

		#if openfljs
		__length = length;
		#end
		__allocated = length;

		endian = defaultEndian;
		objectEncoding = defaultObjectEncoding;
		position = 0;
		__shareable = false;
	}

	public function atomicCompareAndSwapIntAt(byteIndex:Int, expectedValue:Int, newValue:Int):Int
	{
		if (byteIndex < 0 || byteIndex > __length - 4 || byteIndex % 4 != 0)
		{
			throw new RangeError("Error #1506: The specified range is invalid.", 1506);
		}

		#if (cpp && !cppia && haxe_ver >= 4.3)
		// In step with threads that write the bytes in any other way too
		return untyped __cpp__("_hx_atomic_compare_exchange((volatile int *)({0}->GetBase() + {1}), {2}, {3})", b, byteIndex, expectedValue, newValue);
		#else
		#if target.threaded
		__atomicMutex.acquire();
		#end

		var value = getInt32(byteIndex);
		if (value == expectedValue) setInt32(byteIndex, newValue);

		#if target.threaded
		__atomicMutex.release();
		#end

		return value;
		#end
	}

	public function atomicCompareAndSwapLength(expectedLength:Int, newLength:Int):Int
	{
		if (this == ApplicationDomain.__domainMemory && newLength < Std.int(ApplicationDomain.MIN_DOMAIN_MEMORY_LENGTH))
		{
			// As in AIR, not the RangeError that the length property throws
			throw new Error("Error #1506: The specified range is invalid.", 1506);
		}

		#if target.threaded
		__atomicMutex.acquire();
		#end

		var oldLength:Int = __length;
		// A negative length changes nothing
		if (oldLength == expectedLength) (this : ByteArray).length = newLength;

		#if target.threaded
		__atomicMutex.release();
		#end

		if (oldLength == expectedLength && newLength < 0)
		{
			// Flash takes it as an unsigned number, and has no memory for that many bytes
			throw new MemoryError("Error #1000: The system is out of memory.", 1000);
		}

		return oldLength;
	}

	public function clear():Void
	{
		if (this == ApplicationDomain.__domainMemory)
		{
			// as in Flash, domain memory keeps at least its minimum length
			throw new RangeError("Error #1506: The specified range is invalid.", 1506);
		}

		// The bytes do not come back when it grows again, unlike those that a shorter length leaves out
		__setData(Bytes.alloc(0));
		__length = 0;
		position = 0;
	}

	public function compress(algorithm:CompressionAlgorithm = ZLIB):Void
	{
		// As in Flash, nothing stays nothing
		if (__length == 0) return;

		#if lime
		#if js
		if (__allocated > __length)
		{
			var cacheLength:Int = __length;
			__length = __allocated;
			var data:Bytes = Bytes.alloc(cacheLength);
			data.blit(0, this, 0, cacheLength);
			__setData(data);
			__length = cacheLength;
		}
		#end

		var limeBytes:LimeBytes = this;

		var bytes = switch (algorithm)
		{
			case CompressionAlgorithm.DEFLATE: limeBytes.compress(DEFLATE);
			case CompressionAlgorithm.LZMA: limeBytes.compress(LZMA);
			default: limeBytes.compress(ZLIB);
		}

		if (bytes != null)
		{
			__setData(bytes);

			__length = __allocated;
			position = __length;
		}
		#end
	}

	public function deflate():Void
	{
		compress(CompressionAlgorithm.DEFLATE);
	}

	#if (openfljs && lime)
	public static function fromArrayBuffer(buffer:ArrayBuffer):ByteArrayData
	{
		return ByteArray.fromArrayBuffer(buffer);
	}
	#end

	public static function fromBytes(bytes:Bytes):ByteArrayData
	{
		var result:ByteArrayData = new ByteArrayData();
		result.__fromBytes(bytes);
		return result;
	}

	public function inflate():Void
	{
		uncompress(CompressionAlgorithm.DEFLATE);
	}

	#if openfljs
	public static function loadFromBytes(bytes:Bytes):Future<ByteArray>
	{
		return ByteArray.loadFromBytes(bytes);
	}

	public static function loadFromFile(path:String):Future<ByteArray>
	{
		return ByteArray.loadFromFile(path);
	}
	#end

	public function readBoolean():Bool
	{
		return readUnsignedByte() != 0;
	}

	public function readByte():Int
	{
		var value:Int = readUnsignedByte();

		if (value & 0x80 != 0)
		{
			return value - 0x100;
		}
		else
		{
			return value;
		}
	}

	public function readBytes(bytes:ByteArray, offset:Int = 0, length:Int = 0):Void
	{
		if (bytes == null) throw new TypeError("Error #2007: Parameter bytes must be non-null.", 2007);
		if (length == 0) length = bytesAvailable;
		__checkAvailable(length);

		if (length > 0 && (offset < 0 || offset + length < 0))
		{
			// Flash takes them as unsigned numbers, whose sum may be too high for one
			if (offset < 0 && offset + length >= 0) throw new RangeError("Error #2006: The supplied index is out of bounds.", 2006);
			throw new MemoryError("Error #1000: The system is out of memory.", 1000);
		}

		if ((bytes : ByteArrayData).__length < offset + length)
		{
			(bytes : ByteArrayData).__resize(offset + length);
		}

		// the position may be past the end
		if (length == 0) return;

		(bytes : ByteArrayData).blit(offset, this, position, length);
		position += length;
	}

	public function readDouble():Float
	{
		__checkAvailable(8);

		if (endian == LITTLE_ENDIAN)
		{
			position += 8;
			return getDouble(position - 8);
		}
		else
		{
			__checkAvailable(8);
			var ch1:Int = readInt();
			var ch2:Int = readInt();

			return FPHelper.i64ToDouble(ch2, ch1);
		}
	}

	public function readFloat():Float
	{
		__checkAvailable(4);

		if (endian == LITTLE_ENDIAN)
		{
			position += 4;
			return getFloat(position - 4);
		}
		else
		{
			return FPHelper.i32ToFloat(readInt());
		}
	}

	public function readInt():Int
	{
		__checkAvailable(4);
		var ch1:Int = readUnsignedByte();
		var ch2:Int = readUnsignedByte();
		var ch3:Int = readUnsignedByte();
		var ch4:Int = readUnsignedByte();

		if (endian == LITTLE_ENDIAN)
		{
			return (ch4 << 24) | (ch3 << 16) | (ch2 << 8) | ch1;
		}
		else
		{
			return (ch1 << 24) | (ch2 << 16) | (ch3 << 8) | ch4;
		}
	}

	public function readInt64():Int64
	{
		__checkAvailable(8);

		var high:Int;
		var low:Int;

		if (endian == LITTLE_ENDIAN)
		{
			low = readUnsignedInt();
			high = readUnsignedInt();
		}
		else
		{
			high = readUnsignedInt();
			low = readUnsignedInt();
		}

		return Int64.make(high, low);
	}

	public function readMultiByte(length:Int, charSet:String):String
	{
		// Flash throws an error for null
		if (charSet == null) return readUTFBytes(length);
		__checkAvailable(length);

		var text = CharacterSet.decode(this, position, length, charSet);
		position += CharacterSet.getReadLength(length, charSet);
		return text;
	}

	public function readObject():Dynamic
	{
		switch (objectEncoding)
		{
			case AMF0, AMF3:
				return AMFReader.readFrom(this, objectEncoding);

			case HXSF:
				var data:String = readUTF();
				return Unserializer.run(data);

			case LARGE_HXSF:
				var data:String = readLargeUTF();
				return Unserializer.run(data);

			case JSON:
				var data:String = readUTF();
				return Json.parse(data);

			case LARGE_JSON:
				var data:String = readLargeUTF();
				return Json.parse(data);

			default:
				return null;
		}
	}

	public function readShort():Int
	{
		__checkAvailable(2);
		var ch1:Int = readUnsignedByte();
		var ch2:Int = readUnsignedByte();

		var value:Int;

		if (endian == LITTLE_ENDIAN)
		{
			value = ((ch2 << 8) | ch1);
		}
		else
		{
			value = ((ch1 << 8) | ch2);
		}

		if ((value & 0x8000) != 0)
		{
			return value - 0x10000;
		}
		else
		{
			return value;
		}
	}

	public function readUnsignedByte():Int
	{
		__checkAvailable(1);
		return get(position++);
	}

	public function readUnsignedInt():Int
	{
		__checkAvailable(4);
		var ch1:Int = readUnsignedByte();
		var ch2:Int = readUnsignedByte();
		var ch3:Int = readUnsignedByte();
		var ch4:Int = readUnsignedByte();

		if (endian == LITTLE_ENDIAN)
		{
			return (ch4 << 24) | (ch3 << 16) | (ch2 << 8) | ch1;
		}
		else
		{
			return (ch1 << 24) | (ch2 << 16) | (ch3 << 8) | ch4;
		}
	}

	public function readUnsignedShort():Int
	{
		__checkAvailable(2);
		var ch1:Int = readUnsignedByte();
		var ch2:Int = readUnsignedByte();

		if (endian == LITTLE_ENDIAN)
		{
			return (ch2 << 8) + ch1;
		}
		else
		{
			return (ch1 << 8) | ch2;
		}
	}

	public function readUTF():String
	{
		var bytesCount:Int = readUnsignedShort();
		return readUTFBytes(bytesCount);
	}

	public function readLargeUTF():String
	{
		var bytesCount:Int = readUnsignedInt();
		return readUTFBytes(bytesCount);
	}

	public function readUTFBytes(length:Int):String
	{
		var text = __readText(length);
		#if (js || hl)
		// As in Flash, the text ends at a zero byte. Other targets have always kept what follows
		var end = text.indexOf("\x00");
		if (end != -1) text = text.substr(0, end);
		#end
		return CharacterSet.withoutMark(text);
	}

	@:noCompletion private function __readText(length:Int):String
	{
		__checkAvailable(length);
		// the position may be past the end
		if (length == 0) return "";

		position += length;

		#if js
		return __decodeUTF8(position - length, length);
		#else
		return __getUTFString(position - length, length);
		#end
	}

	#if js
	/**
		Haxe's `getString()` has a RangeError of the browser's for some bytes
		that are not UTF-8, and takes a good character with others. Flash
		Player makes a character of each byte that is not part of one.
	**/
	@:noCompletion private function __decodeUTF8(start:Int, length:Int):String
	{
		var result = "";
		var end = start + length;
		while (start < end)
		{
			var code = get(start++);
			var count = code < 0xC0 ? 0 : (code < 0xE0 ? 1 : (code < 0xF0 ? 2 : 3));
			if (count > 0 && start + count <= end)
			{
				var value = code & (0x3F >> count);
				var i = 0;
				while (i < count && (get(start + i) & 0xC0) == 0x80)
				{
					value = (value << 6) | (get(start + i) & 0x3F);
					i++;
				}
				// a character that takes more bytes than it needs is none
				if (i == count && value >= (count == 1 ? 0x80 : (count == 2 ? 0x800 : 0x10000)))
				{
					code = value;
					start += count;
				}
			}
			if (code >= 0x10000)
			{
				result += String.fromCharCode(0xD800 | (((code - 0x10000) >> 10) & 0x3FF));
				code = 0xDC00 | (code & 0x3FF);
			}
			result += String.fromCharCode(code);
		}
		return result;
	}
	#end

	override public function toString():String
	{
		// As in Flash, a mark at the start says that the text is written in UTF-16, or in UTF-8
		if (__length > 2)
		{
			var mark = get(0) << 8 | get(1);
			if (mark == 0xFFFE || mark == 0xFEFF) return CharacterSet.decodeUTF16(this, 2, __length, mark == 0xFEFF);
		}
		return CharacterSet.withoutMark(#if js __decodeUTF8(0, __length) #else __getUTFString(0, __length) #end);
	}

	public function uncompress(algorithm:CompressionAlgorithm = ZLIB):Void
	{
		// as in Flash, there is no error without data
		if (__length == 0) return;

		#if lime
		#if js
		if (__allocated > __length)
		{
			var cacheLength:Int = __length;
			__length = __allocated;
			var data:Bytes = Bytes.alloc(cacheLength);
			data.blit(0, this, 0, cacheLength);
			__setData(data);
			__length = cacheLength;
		}
		#end

		var limeBytes:LimeBytes = this;

		var bytes = switch (algorithm)
		{
			case CompressionAlgorithm.DEFLATE: limeBytes.decompress(DEFLATE);
			case CompressionAlgorithm.LZMA: limeBytes.decompress(LZMA);
			default: limeBytes.decompress(ZLIB);
		};

		if (bytes != null)
		{
			__setData(bytes);

			__length = __allocated;
		}
		else
		{
			throw new IOError("Error #2058: There was an error decompressing the data.", 2058);
		}
		#end

		position = 0;
	}

	public function writeBoolean(value:Bool):Void
	{
		this.writeByte(value ? 1 : 0);
	}

	public function writeByte(value:Int):Void
	{
		__resize(position + 1);
		set(position++, value & 0xFF);
	}

	public function writeBytes(bytes:ByteArray, offset:UInt = 0, length:UInt = 0):Void
	{
		if (bytes.length == 0) return;

		var first:Int = offset;
		var count:Int = length;
		var available:Int = (bytes : ByteArrayData).__length - first;
		var limit = available;
		#if neko
		// It has always given what the buffer holds behind the end as well
		if (count != 0) limit = (bytes : ByteArrayData).__allocated - first;
		#end
		if (first < 0 || limit < 0 || count < 0 || count > limit)
		{
			throw new RangeError("Error #2006: The supplied index is out of bounds.", 2006);
		}
		if (count == 0) count = available;

		__resize(position + count);
		blit(position, (bytes : ByteArrayData), first, count);

		position += count;
	}

	public function writeDouble(value:Float):Void
	{
		var int64:Int64 = FPHelper.doubleToI64(value);

		if (endian == LITTLE_ENDIAN)
		{
			writeInt(int64.low);
			writeInt(int64.high);
		}
		else
		{
			writeInt(int64.high);
			writeInt(int64.low);
		}
	}

	public function writeFloat(value:Float):Void
	{
		if (endian == LITTLE_ENDIAN)
		{
			__resize(position + 4);
			setFloat(position, value);
			position += 4;
		}
		else
		{
			var int:Int = FPHelper.floatToI32(value);
			writeInt(int);
		}
	}

	public function writeInt(value:Int):Void
	{
		__resize(position + 4);

		if (endian == LITTLE_ENDIAN)
		{
			set(position++, value & 0xFF);
			set(position++, (value >> 8) & 0xFF);
			set(position++, (value >> 16) & 0xFF);
			set(position++, (value >> 24) & 0xFF);
		}
		else
		{
			set(position++, (value >> 24) & 0xFF);
			set(position++, (value >> 16) & 0xFF);
			set(position++, (value >> 8) & 0xFF);
			set(position++, value & 0xFF);
		}
	}

	public function writeInt64(value:Int64):Void
	{
		if (endian == LITTLE_ENDIAN)
		{
			writeUnsignedInt(value.low);
			writeUnsignedInt(value.high);
		}
		else
		{
			writeUnsignedInt(value.high);
			writeUnsignedInt(value.low);
		}
	}

	public function writeMultiByte(value:String, charSet:String):Void
	{
		// Flash throws an error for null
		if (value == null) return;
		if (charSet == null) return writeUTFBytes(value);

		writeBytes(CharacterSet.encode(value, charSet));
	}

	public function writeObject(object:Dynamic):Void
	{
		switch (objectEncoding)
		{
			case AMF0, AMF3:
				AMFWriter.writeTo(this, objectEncoding, object);

			case HXSF:
				var value:String = Serializer.run(object);
				writeUTF(value);

			case LARGE_HXSF:
				var value:String = Serializer.run(object);
				writeLargeUTF(value);

			case JSON:
				var value:String = Json.stringify(object);
				writeUTF(value);

			case LARGE_JSON:
				var value:String = Json.stringify(object);
				writeLargeUTF(value);

			default:
				return;
		}
	}

	public function writeShort(value:Int):Void
	{
		__resize(position + 2);

		if (endian == LITTLE_ENDIAN)
		{
			set(position++, value);
			set(position++, value >> 8);
		}
		else
		{
			set(position++, value >> 8);
			set(position++, value);
		}
	}

	public function writeUnsignedInt(value:Int):Void
	{
		writeInt(value);
	}

	public function writeUTF(value:String):Void
	{
		// On C++, null has always been written as an empty text
		#if !cpp
		if (value == null) throw new TypeError("Error #2007: Parameter value must be non-null.", 2007);
		#end
		var bytes:Bytes = Bytes.ofString(value);

		if (bytes.length > 65535)
		{
			throw new RangeError("Error #2006: The supplied index is out of bounds.", 2006);
		}

		writeShort(bytes.length);
		writeBytes(bytes);
	}

	public function writeLargeUTF(value:String):Void
	{
		var bytes:Bytes = Bytes.ofString(value);

		writeUnsignedInt(bytes.length);
		writeBytes(bytes);
	}

	public function writeUTFBytes(value:String):Void
	{
		#if !cpp
		if (value == null) throw new TypeError("Error #2007: Parameter value must be non-null.", 2007);
		#end
		var bytes:Bytes = Bytes.ofString(value);
		writeBytes(bytes);
	}

	// Haxe's serializer knows Bytes but not what extends it: it writes the fields one by one, which cannot be read
	// back, or cannot write it at all
	@:keep @:noCompletion private function hxSerialize(serializer:haxe.Serializer):Void
	{
		serializer.serialize(sub(0, __length));
	}

	@:keep @:noCompletion private function hxUnserialize(unserializer:haxe.Unserializer):Void
	{
		__fromBytes(unserializer.unserialize());
		endian = defaultEndian;
		objectEncoding = defaultObjectEncoding;
		position = 0;
		__shareable = false;
	}

	@:noCompletion private function __fromBytes(bytes:Bytes):Void
	{
		__setData(bytes);
		__length = bytes.length;
	}

	/**
		Throws an error if there are not as many bytes to read, before any of
		them is taken: the position stays, so that a program can read again
		when more has come. A length above 2147483647 is negative here.
	**/
	@:noCompletion private function __checkAvailable(count:Int):Void
	{
		if (count < 0 || count > (bytesAvailable : Int))
		{
			throw new EOFError("Error #2030: End of file was encountered.", 2030);
		}
	}

	@:noCompletion private function __getUTFString(pos:Int, length:Int):String
	{
		#if neko
		// Neko's strings hold the bytes themselves
		return getString(pos, length);
		#else
		var end = pos + length;
		var i = pos;

		while (i < end && get(i) < 0x80)
		{
			// HashLink's getString() ends at a zero byte, and what follows would be added to it
			#if hl if (get(i) == 0) break; #end
			i++;
		}

		if (i == end)
		{
			return getString(pos, length);
		}

		// Decoded as Flash Player decodes it: a three-byte sequence may encode a surrogate, as
		// CESU-8 and Java's writeUTF write a character above U+FFFF, and a byte that starts no
		// valid sequence stands for the character of the same value
		var buffer = new StringBuf();
		if (i > pos)
		{
			buffer.add(getString(pos, i - pos));
		}

		var high = -1;

		while (i < end)
		{
			var c = get(i);
			var code = c;
			var size = 1;

			if (c >= 0xC0 && c < 0xE0)
			{
				if (i + 1 < end && (get(i + 1) & 0xC0) == 0x80)
				{
					var value = ((c & 0x1F) << 6) | (get(i + 1) & 0x3F);
					if (value >= 0x80)
					{
						code = value;
						size = 2;
					}
				}
			}
			else if (c >= 0xE0 && c < 0xF0)
			{
				if (i + 2 < end && (get(i + 1) & 0xC0) == 0x80 && (get(i + 2) & 0xC0) == 0x80)
				{
					var value = ((c & 0x0F) << 12) | ((get(i + 1) & 0x3F) << 6) | (get(i + 2) & 0x3F);
					if (value >= 0x800)
					{
						code = value;
						size = 3;
					}
				}
			}
			else if (c >= 0xF0)
			{
				// Flash Player reads a lead byte from 0xF8 as one from 0xF0 to 0xF7
				if (i + 3 < end && (get(i + 1) & 0xC0) == 0x80 && (get(i + 2) & 0xC0) == 0x80 && (get(i + 3) & 0xC0) == 0x80)
				{
					var value = ((c & 0x07) << 18) | ((get(i + 1) & 0x3F) << 12) | ((get(i + 2) & 0x3F) << 6) | (get(i + 3) & 0x3F);
					if (value >= 0x10000)
					{
						// Its surrogates keep 10 bits each, past U+10FFFF too
						code = 0x10000 + ((value - 0x10000) & 0xFFFFF);
						size = 4;
					}
				}
			}

			i += size;

			// A surrogate with no partner becomes U+FFFD: not every target's strings can hold one
			if (high != -1)
			{
				if (code >= 0xDC00 && code < 0xE000)
				{
					buffer.addChar(0x10000 + ((high - 0xD800) << 10) + (code - 0xDC00));
					high = -1;
					continue;
				}

				buffer.addChar(0xFFFD);
				high = -1;
			}

			if (code >= 0xD800 && code < 0xDC00)
			{
				high = code;
			}
			else if (code >= 0xDC00 && code < 0xE000)
			{
				buffer.addChar(0xFFFD);
			}
			else
			{
				buffer.addChar(code);
			}
		}

		if (high != -1)
		{
			buffer.addChar(0xFFFD);
		}

		return buffer.toString();
		#end
	}

	@:noCompletion private function __resize(size:Int):Void
	{
		if (size > __allocated)
		{
			var bytes:Bytes = Bytes.alloc(((size + 1) * 3) >> 1);
			// Neko's Bytes.alloc already gives zeros, and its fill writes one byte at a time
			#if (sys && !neko)
			bytes.fill(__allocated, bytes.length - __allocated, 0);
			#end

			if (__allocated > 0)
			{
				var cacheLength:Int = __length;
				__length = __allocated;
				bytes.blit(0, this, 0, __allocated);
				__length = cacheLength;
			}

			__setData(bytes);
		}

		if (__length < size)
		{
			__length = size;
		}
	}

	@:noCompletion private inline function __setData(bytes:Bytes):Void
	{
		#if eval
		// TODO: Not quite correct, but this will probably
		// not be called while in a macro
		var count:Int = bytes.length < __length ? bytes.length : __length;
		for (i in 0...count)
			set(i, bytes.get(i));
		#else
		b = bytes.b;
		#end

		__allocated = bytes.length;

		#if js
		data = bytes.data;
		#end
	}

	// Get & Set Methods
	@:noCompletion private inline function get_bytesAvailable():Int
	{
		// a position above 2147483647 is negative here
		return position >= 0 && position < __length ? __length - position : 0;
	}

	@:noCompletion private inline static function get_defaultEndian():Endian
	{
		if (__defaultEndian == null)
		{
			#if openfl_big_endian
			__defaultEndian = BIG_ENDIAN;
			#elseif lime
			if (System.endianness == LITTLE_ENDIAN)
			{
				__defaultEndian = LITTLE_ENDIAN;
			}
			else
			{
				__defaultEndian = BIG_ENDIAN;
			}
			#else
			__defaultEndian = LITTLE_ENDIAN;
			#end
		}

		return __defaultEndian;
	}

	@:noCompletion private inline static function set_defaultEndian(value:Endian):Endian
	{
		return __defaultEndian = value;
	}

	@:noCompletion private inline function get_endian():Endian
	{
		return __endian;
	}

	@:noCompletion private inline function set_endian(value:Endian):Endian
	{
		return __endian = value;
	}

	@:noCompletion private inline function get_shareable():Bool
	{
		return __shareable;
	}

	@:noCompletion private function set_shareable(value:Bool):Bool
	{
		// As in Flash, a ByteArray that was shareable once stays so
		if (value) __shareable = true;
		return value;
	}

	#if !openfljs
	@:noCompletion private inline function get___length():Int
	{
		return length;
	}

	@:noCompletion private inline function set___length(value:Int):Int
	{
		return length = value;
	}
	#end
}
#else
#if flash
@:native("flash.utils.ByteArray")
#end
@SuppressWarnings("checkstyle:FieldDocComment")
@:noCompletion @:dox(hide) extern class ByteArrayData implements IDataOutput implements IDataInput implements ArrayAccess<Int>
{
	#if flash
	public static var defaultEndian(get, set):Endian;
	private static inline function get_defaultEndian():Endian
	{
		return BIG_ENDIAN;
	}
	private static inline function set_defaultEndian(value:Endian):Endian
	{
		return value;
	}
	#else
	public static var defaultEndian:Endian;
	#end

	#if flash
	#if (haxe_ver < 4.3)
	public static var defaultObjectEncoding:ObjectEncoding;
	public var bytesAvailable(default, never):UInt;
	public var endian:Endian;
	public var length:UInt;
	public var objectEncoding:ObjectEncoding;
	public var position:UInt;
	@:require(flash11_4) public var shareable:Bool;
	#else
	@:flash.property static var defaultObjectEncoding(get, set):ObjectEncoding;
	@:flash.property var bytesAvailable(get, never):UInt;
	@:flash.property var endian(get, set):Endian;
	@:flash.property var length(get, set):UInt;
	@:flash.property var objectEncoding(get, set):ObjectEncoding;
	@:flash.property var position(get, set):UInt;
	@:flash.property @:require(flash11_4) var shareable(get, set):Bool;
	private static function get_defaultObjectEncoding():ObjectEncoding;
	private function get_bytesAvailable():UInt;
	private function get_endian():Endian;
	private function get_length():UInt;
	private function get_objectEncoding():ObjectEncoding;
	private function get_position():UInt;
	private function get_shareable():Bool;
	private static function set_defaultObjectEncoding(value:ObjectEncoding):ObjectEncoding;
	private function set_endian(value:Endian):Endian;
	private function set_length(value:UInt):UInt;
	private function set_objectEncoding(value:ObjectEncoding):ObjectEncoding;
	private function set_position(value:UInt):UInt;
	private function set_shareable(value:Bool):Bool;
	#end
	#else
	static var defaultObjectEncoding(get, set):ObjectEncoding;
	var bytesAvailable(get, never):UInt;
	var endian(get, set):Endian;
	var length(get, set):UInt;
	var objectEncoding:ObjectEncoding;
	var position(get, set):UInt;
	var shareable(get, set):Bool;
	private static function get_defaultObjectEncoding():ObjectEncoding;
	private function get_bytesAvailable():UInt;
	private function get_endian():Endian;
	private function get_length():UInt;
	private function get_objectEncoding():ObjectEncoding;
	private function get_position():UInt;
	private function get_shareable():Bool;
	private static function set_defaultObjectEncoding(value:ObjectEncoding):ObjectEncoding;
	private function set_endian(value:Endian):Endian;
	private function set_length(value:UInt):UInt;
	private function set_objectEncoding(value:ObjectEncoding):ObjectEncoding;
	private function set_position(value:UInt):UInt;
	private function set_shareable(value:Bool):Bool;
	#end

	public function new();

	@:noCompletion @:dox(hide) #if flash @:require(flash11_4) #end public function atomicCompareAndSwapIntAt(byteIndex:Int, expectedValue:Int, newValue:Int):Int;
	@:noCompletion @:dox(hide) #if flash @:require(flash11_4) #end public function atomicCompareAndSwapLength(expectedLength:Int, newLength:Int):Int;

	#if !flash
	// OpenFL's own classes use these, and they are compiled for the documentation too
	@:noCompletion private function __resize(size:Int):Void;
	@:noCompletion @:dox(hide) public function blit(pos:Int, src:Bytes, srcpos:Int, len:Int):Void;
	@:noCompletion @:dox(hide) public function fill(pos:Int, len:Int, value:Int):Void;
	#end

	/**
		Clears the contents of the byte array and resets the `length`
		and `position` properties to 0. Calling this method explicitly
		frees up the memory used by the ByteArray instance.

	**/
	public function clear():Void;

	/**
		Compresses the byte array. The entire byte array is compressed. For
		content running in Adobe AIR, you can specify a compression algorithm by
		passing a value (defined in the CompressionAlgorithm class) as the
		`algorithm` parameter. Flash Player supports only the default
		algorithm, zlib.

		After the call, the `length` property of the ByteArray is
		set to the new length. The `position` property is set to the
		end of the byte array.

		The zlib compressed data format is described at
		[http://www.ietf.org/rfc/rfc1950.txt](http://www.ietf.org/rfc/rfc1950.txt).

		The deflate compression algorithm is described at
		[http://www.ietf.org/rfc/rfc1951.txt](http://www.ietf.org/rfc/rfc1951.txt).

		The deflate compression algorithm is used in several compression
		formats, such as zlib, gzip, some zip implementations, and others. When
		data is compressed using one of those compression formats, in addition to
		storing the compressed version of the original data, the compression
		format data (for example, the .zip file) includes metadata information.
		Some examples of the types of metadata included in various file formats
		are file name, file modification date/time, original file size, optional
		comments, checksum data, and more.

		For example, when a ByteArray is compressed using the zlib algorithm,
		the resulting ByteArray is structured in a specific format. Certain bytes
		contain metadata about the compressed data, while other bytes contain the
		actual compressed version of the original ByteArray data. As defined by
		the zlib compressed data format specification, those bytes (that is, the
		portion containing the compressed version of the original data) are
		compressed using the deflate algorithm. Consequently those bytes are
		identical to the result of calling
		`compress(CompressionAlgorithm.DEFLATE)` on the original ByteArray.
		However, the result from `compress(CompressionAlgorithm.ZLIB)` includes
		the extra metadata, while the `compress(CompressionAlgorithm.DEFLATE)`
		result includes only the compressed version of the original ByteArray
		data and nothing else.

		In order to use the deflate format to compress a ByteArray instance's
		data in a specific format such as gzip or zip, you cannot simply call
		`compress(CompressionAlgorithm.DEFLATE)`. You must create a
		ByteArray structured according to the compression format's specification,
		including the appropriate metadata as well as the compressed data obtained
		using the deflate format. Likewise, in order to decode data compressed in
		a format such as gzip or zip, you can't simply call
		`uncompress(CompressionAlgorithm.DEFLATE)` on that data. First,
		you must separate the metadata from the compressed data, and you can then
		use the deflate format to decompress the compressed data.

	**/
	public function compress(?algorithm:CompressionAlgorithm):Void;

	/**
		Compresses the byte array using the deflate compression algorithm. The
		entire byte array is compressed.

		After the call, the `length` property of the ByteArray is
		set to the new length. The `position` property is set to the
		end of the byte array.

		The deflate compression algorithm is described at
		[http://www.ietf.org/rfc/rfc1951.txt](http://www.ietf.org/rfc/rfc1951.txt).

		In order to use the deflate format to compress a ByteArray instance's
		data in a specific format such as gzip or zip, you cannot simply call
		`deflate()`. You must create a ByteArray structured according
		to the compression format's specification, including the appropriate
		metadata as well as the compressed data obtained using the deflate format.
		Likewise, in order to decode data compressed in a format such as gzip or
		zip, you can't simply call `inflate()` on that data. First, you
		must separate the metadata from the compressed data, and you can then use
		the deflate format to decompress the compressed data.

	**/
	public function deflate():Void;

	/**
		Decompresses the byte array using the deflate compression algorithm. The
		byte array must have been compressed using the same algorithm.

		After the call, the `length` property of the ByteArray is
		set to the new length. The `position` property is set to 0.

		The deflate compression algorithm is described at
		[http://www.ietf.org/rfc/rfc1951.txt](http://www.ietf.org/rfc/rfc1951.txt).

		In order to decode data compressed in a format that uses the deflate
		compression algorithm, such as data in gzip or zip format, it will not
		work to simply call `inflate()` on a ByteArray containing the
		compression formation data. First, you must separate the metadata that is
		included as part of the compressed data format from the actual compressed
		data. For more information, see the `compress()` method
		description.

		@throws IOError The data is not valid compressed data; it was not
						compressed with the same compression algorithm used to
						compress.
	**/
	public function inflate():Void;

	/**
		Reads a Boolean value from the byte stream. A single byte is read, and
		`true` is returned if the byte is nonzero, `false`
		otherwise.

		@return Returns `true` if the byte is nonzero,
				`false` otherwise.
		@throws EOFError There is not sufficient data available to read.
	**/
	public function readBoolean():Bool;

	/**
		Reads a signed byte from the byte stream.

		The returned value is in the range -128 to 127.

		@return An integer between -128 and 127.
		@throws EOFError There is not sufficient data available to read.
	**/
	public function readByte():Int;

	/**
		Reads the number of data bytes, specified by the `length`
		parameter, from the byte stream. The bytes are read into the ByteArray
		object specified by the `bytes` parameter, and the bytes are
		written into the destination ByteArray starting at the position specified
		by `offset`.

		@param bytes  The ByteArray object to read data into.
		@param offset The offset (position) in `bytes` at which the
					  read data should be written.
		@param length The number of bytes to read. The default value of 0 causes
					  all available data to be read.
		@throws EOFError   There is not sufficient data available to read.
		@throws RangeError The value of the supplied offset and length, combined,
						   is greater than the maximum for a uint.
	**/
	public function readBytes(bytes:ByteArray, offset:UInt = 0, length:UInt = 0):Void;

	/**
		Reads an IEEE 754 double-precision(64-bit) floating-point number from the
		byte stream.

		@return A double-precision(64-bit) floating-point number.
		@throws EOFError There is not sufficient data available to read.
	**/
	public function readDouble():Float;

	/**
		Reads an IEEE 754 single-precision(32-bit) floating-point number from the
		byte stream.

		@return A single-precision(32-bit) floating-point number.
		@throws EOFError There is not sufficient data available to read.
	**/
	public function readFloat():Float;

	/**
		Reads a signed 32-bit integer from the byte stream.

		The returned value is in the range -2147483648 to 2147483647.

		@return A 32-bit signed integer between -2147483648 and 2147483647.
		@throws EOFError There is not sufficient data available to read.
	**/
	public function readInt():Int;

	/**
		Reads a signed 64-bit integer from the byte stream.
		The returned value is in the range −9223372036854775808 to 9223372036854775807.
		@return A 64-bit signed integer between −9223372036854775808 to 9223372036854775807.
		@throws EOFError There is not sufficient data available to read.
	**/
	public inline function readInt64():Int64
	{
		if (position + 8 > length)
		{
			throw new EOFError("Error #2030: End of file was encountered.", 2030);
		}

		var high:Int;
		var low:Int;

		if (endian == LITTLE_ENDIAN)
		{
			low = readUnsignedInt();
			high = readUnsignedInt();
		}
		else
		{
			high = readUnsignedInt();
			low = readUnsignedInt();
		}

		return Int64.make(high, low);
	}

	/**
		Reads a multibyte string of specified length from the byte stream using
		the specified character set.

		@param length  The number of bytes from the byte stream to read.
		@param charSet The string denoting the character set to use to interpret
					   the bytes. Possible character set strings include
					   `"shift-jis"`, `"cn-gb"`,
					   `"iso-8859-1"`, and others. For a complete list,
					   see <a href="../../charset-codes.html">Supported Character
					   Sets</a>.

					   **Note:** If the value for the `charSet`
					   parameter is not recognized by the current system, the
					   application uses the system's default code page as the
					   character set. For example, a value for the
					   `charSet` parameter, as in
					   `myTest.readMultiByte(22, "iso-8859-01")` that
					   uses `01` instead of `1` might work
					   on your development system, but not on another system. On
					   the other system, the application will use the system's
					   default code page.
		@return UTF-8 encoded string.
		@throws EOFError There is not sufficient data available to read.
	**/
	public function readMultiByte(length:UInt, charSet:String):String;

	/**
		Reads an object from the byte array, encoded in AMF serialized format.

		@return The deserialized object.
		@throws EOFError There is not sufficient data available to read.
	**/
	public function readObject():Dynamic;

	/**
		Reads a signed 16-bit integer from the byte stream.

		The returned value is in the range -32768 to 32767.

		@return A 16-bit signed integer between -32768 and 32767.
		@throws EOFError There is not sufficient data available to read.
	**/
	public function readShort():Int;

	/**
		Reads a UTF-8 string from the byte stream. The string is assumed to be
		prefixed with an unsigned short indicating the length in bytes.

		@return UTF-8 encoded string.
		@throws EOFError There is not sufficient data available to read.
	**/
	public function readUTF():String;

	/**
		Reads a UTF-8 string from the byte stream. The string is assumed to be
		prefixed with an unsigned integer indicating the length in bytes.

		@return UTF-8 encoded string.
		@throws EOFError There is not sufficient data available to read.
	**/
	public function readUTF32():String;

	/**
		Reads a sequence of UTF-8 bytes specified by the `length`
		parameter from the byte stream and returns a string.

		@param length An unsigned short indicating the length of the UTF-8 bytes.
		@return A string composed of the UTF-8 bytes of the specified length.
		@throws EOFError There is not sufficient data available to read.
	**/
	public function readUTFBytes(length:UInt):String;
	#if !flash
	@:noCompletion private function __readText(length:Int):String;
	#end

	/**
		Reads an unsigned byte from the byte stream.

		The returned value is in the range 0 to 255.

		@return A 32-bit unsigned integer between 0 and 255.
		@throws EOFError There is not sufficient data available to read.
	**/
	public function readUnsignedByte():UInt;

	/**
		Reads an unsigned 32-bit integer from the byte stream.

		The returned value is in the range 0 to 4294967295.

		@return A 32-bit unsigned integer between 0 and 4294967295.
		@throws EOFError There is not sufficient data available to read.
	**/
	public function readUnsignedInt():UInt;

	/**
		Reads an unsigned 16-bit integer from the byte stream.

		The returned value is in the range 0 to 65535.

		@return A 16-bit unsigned integer between 0 and 65535.
		@throws EOFError There is not sufficient data available to read.
	**/
	public function readUnsignedShort():UInt;

	/**
		Converts the byte array to a string. If the data in the array begins with
		a Unicode byte order mark, the application will honor that mark when
		converting to a string. If `System.useCodePage` is set to
		`true`, the application will treat the data in the array as
		being in the current system code page when converting.

		@return The string representation of the byte array.
	**/
	public function toString():String;

	/**
		Decompresses the byte array. For content running in Adobe AIR, you can
		specify a compression algorithm by passing a value (defined in the
		CompressionAlgorithm class) as the `algorithm` parameter. The
		byte array must have been compressed using the same algorithm. Flash
		Player supports only the default algorithm, zlib.

		After the call, the `length` property of the ByteArray is
		set to the new length. The `position` property is set to 0.

		The zlib compressed data format is described at
		[http://www.ietf.org/rfc/rfc1950.txt](http://www.ietf.org/rfc/rfc1950.txt).

		The deflate compression algorithm is described at
		[http://www.ietf.org/rfc/rfc1951.txt](http://www.ietf.org/rfc/rfc1951.txt).

		In order to decode data compressed in a format that uses the deflate
		compression algorithm, such as data in gzip or zip format, it will not
		work to call `uncompress(CompressionAlgorithm.DEFLATE)` on a
		ByteArray containing the compression formation data. First, you must
		separate the metadata that is included as part of the compressed data
		format from the actual compressed data. For more information, see the
		`compress()` method description.

		@throws IOError The data is not valid compressed data; it was not
						compressed with the same compression algorithm used to
						compress.
	**/
	public function uncompress(?algorithm:CompressionAlgorithm):Void;

	/**
		Writes a Boolean value. A single byte is written according to the
		`value` parameter, either 1 if `true` or 0 if
		`false`.

		@param value A Boolean value determining which byte is written. If the
					 parameter is `true`, the method writes a 1; if
					 `false`, the method writes a 0.
	**/
	public function writeBoolean(value:Bool):Void;

	/**
		Writes a byte to the byte stream.

		The low 8 bits of the parameter are used. The high 24 bits are ignored.


		@param value A 32-bit integer. The low 8 bits are written to the byte
					 stream.
	**/
	public function writeByte(value:Int):Void;

	/**
		Writes a sequence of `length` bytes from the specified byte
		array, `bytes`, starting `offset`(zero-based index)
		bytes into the byte stream.

		If the `length` parameter is omitted, the default length of
		0 is used; the method writes the entire buffer starting at
		`offset`. If the `offset` parameter is also omitted,
		the entire buffer is written.

		If `offset` or `length` is out of range, they are
		clamped to the beginning and end of the `bytes` array.

		@param bytes  The ByteArray object.
		@param offset A zero-based index indicating the position into the array to
					  begin writing.
		@param length An unsigned integer indicating how far into the buffer to
					  write.
	**/
	public function writeBytes(bytes:ByteArray, offset:UInt = 0, length:UInt = 0):Void;

	/**
		Writes an IEEE 754 double-precision(64-bit) floating-point number to the
		byte stream.

		@param value A double-precision(64-bit) floating-point number.
	**/
	public function writeDouble(value:Float):Void;

	/**
		Writes an IEEE 754 single-precision(32-bit) floating-point number to the
		byte stream.

		@param value A single-precision(32-bit) floating-point number.
	**/
	public function writeFloat(value:Float):Void;

	/**
		Writes a 32-bit signed integer to the byte stream.

		@param value An integer to write to the byte stream.
	**/
	public function writeInt(value:Int):Void;

	/**
		Writes a 64-bit signed integer to the byte stream.
		@param value An integer to write to the byte stream.
	**/
	public inline function writeInt64(value:Int64):Void
	{
		if (endian == LITTLE_ENDIAN)
		{
			writeUnsignedInt(value.low);
			writeUnsignedInt(value.high);
		}
		else
		{
			writeUnsignedInt(value.high);
			writeUnsignedInt(value.low);
		}
	}

	/**
		Writes a multibyte string to the byte stream using the specified character
		set.

		@param value   The string value to be written.
		@param charSet The string denoting the character set to use. Possible
					   character set strings include `"shift-jis"`,
					   `"cn-gb"`, `"iso-8859-1"`, and
					   others. For a complete list, see <a
					   href="../../charset-codes.html">Supported Character
					   Sets</a>.
	**/
	public function writeMultiByte(value:String, charSet:String):Void;

	/**
		Writes an object into the byte array in AMF serialized format.

		@param object The object to serialize.
	**/
	public function writeObject(object:Dynamic):Void;

	/**
		Writes a 16-bit integer to the byte stream. The low 16 bits of the
		parameter are used. The high 16 bits are ignored.

		@param value 32-bit integer, whose low 16 bits are written to the byte
					 stream.
	**/
	public function writeShort(value:Int):Void;

	/**
		Writes a UTF-8 string to the byte stream. The length of the UTF-8 string
		in bytes is written first, as a 16-bit integer, followed by the bytes
		representing the characters of the string.

		@param value The string value to be written.
		@throws RangeError If the length is larger than 65535.
	**/
	public function writeUTF(value:String):Void;

	/**
		Writes a UTF-8 string to the byte stream. The length of the UTF-8 string
		in bytes is written first, as a 32-bit integer, followed by the bytes
		representing the characters of the string.

		@param value The string value to be written.
	**/
	public function writeUTF32(value:String):Void;

	/**
		Writes a UTF-8 string to the byte stream. Similar to the
		`writeUTF()` method, but `writeUTFBytes()` does not
		prefix the string with a 16-bit length word.

		@param value The string value to be written.
	**/
	public function writeUTFBytes(value:String):Void;

	/**
		Writes a 32-bit unsigned integer to the byte stream.

		@param value An unsigned integer to write to the byte stream.
	**/
	public function writeUnsignedInt(value:UInt):Void;
}
#end
