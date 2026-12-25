package openfl.data;

#if (!flash && (!flash_doc_gen || air_doc_gen))
/**
	The SQLMode class defines the constants for the values of the `openMode`
	parameter of the `SQLConnection.open()` and `SQLConnection.openAsync()`
	methods.
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract SQLMode(String) from String to String
{
	/**
		The connection is opened for reading and writing, and the database file is
		created if it does not exist. This is the default.
	**/
	public var CREATE = "create";

	/**
		The connection is opened for reading only. The file must exist.
	**/
	public var READ = "read";

	/**
		The connection is opened for reading and writing, but no file is created: if
		the file does not exist, opening it fails.
	**/
	public var UPDATE = "update";
}
#else
#if air
typedef SQLMode = flash.data.SQLMode;
#end
#end
