package flash.net;

#if flash
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract ObjectEncoding(UInt) from Int to Int from UInt to UInt
{
	public var AMF0 = 0;
	public var AMF3 = 3;
	public var HXSF = 10;
	public var JSON = 12;
	public var DEFAULT = 3;

	public static var dynamicPropertyWriter(get, set):IDynamicPropertyWriter;

	private static function get_dynamicPropertyWriter():IDynamicPropertyWriter
	{
		return __getClass().dynamicPropertyWriter;
	}

	private static function set_dynamicPropertyWriter(value:IDynamicPropertyWriter):IDynamicPropertyWriter
	{
		return __getClass().dynamicPropertyWriter = value;
	}

	// this abstract has the name of the class, so the class itself is asked for
	private static function __getClass():Dynamic
	{
		return untyped __global__["flash.utils.getDefinitionByName"]("flash.net.ObjectEncoding");
	}
}
#else
typedef ObjectEncoding = openfl.net.ObjectEncoding;
#end
