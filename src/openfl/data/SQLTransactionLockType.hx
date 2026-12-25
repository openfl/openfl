package openfl.data;

#if (!flash && (!flash_doc_gen || air_doc_gen))
/**
	The SQLTransactionLockType class defines the constants for the values of the
	`option` parameter of the `SQLConnection.begin()` method: when the database
	is locked, and against what.
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract SQLTransactionLockType(String) from String to String
{
	/**
		The database is locked by the first statement that reads or writes. This is
		the default.
	**/
	public var DEFERRED = "deferred";

	/**
		The database is locked at once, and no other connection can read or write
		until the transaction ends.
	**/
	public var EXCLUSIVE = "exclusive";

	/**
		The database is locked at once. Other connections can read it, but not write
		until the transaction ends.
	**/
	public var IMMEDIATE = "immediate";
}
#else
#if air
typedef SQLTransactionLockType = flash.data.SQLTransactionLockType;
#end
#end
