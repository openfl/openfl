package openfl.errors;

#if (!flash && (!flash_doc_gen || air_doc_gen))
/**
	The SQLErrorOperation class defines the constants for the values of the
	`operation` property of a SQLError object: the call that failed.
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract SQLErrorOperation(String) from String to String
{
	/**
		The error arose in a call of `SQLConnection.analyze()`.
	**/
	public var ANALYZE = "analyze";

	/**
		The error arose in a call of `SQLConnection.attach()`.
	**/
	public var ATTACH = "attach";

	/**
		The error arose in a call of `SQLConnection.begin()`.
	**/
	public var BEGIN = "begin";

	/**
		The error arose in a call of `SQLConnection.close()`.
	**/
	public var CLOSE = "close";

	/**
		The error arose in a call of `SQLConnection.commit()`.
	**/
	public var COMMIT = "commit";

	/**
		The error arose in a call of `SQLConnection.compact()`.
	**/
	public var COMPACT = "compact";

	/**
		The error arose in a call of `SQLConnection.deanalyze()`.
	**/
	public var DEANALYZE = "deanalyze";

	/**
		The error arose in a call of `SQLConnection.detach()`.
	**/
	public var DETACH = "detach";

	/**
		The error arose in a call of `SQLStatement.execute()` or
		`SQLStatement.next()`.
	**/
	public var EXECUTE = "execute";

	/**
		The error arose in a call of `SQLConnection.open()` or
		`SQLConnection.openAsync()`.
	**/
	public var OPEN = "open";

	/**
		The error arose in a call of `SQLConnection.reencrypt()`.
	**/
	public var REENCRYPT = "reencrypt";

	/**
		The error arose in a call of `SQLConnection.releaseSavepoint()`.
	**/
	public var RELEASE_SAVEPOINT = "releaseSavepoint";

	/**
		The error arose in a call of `SQLConnection.rollback()`.
	**/
	public var ROLLBACK = "rollback";

	/**
		The error arose in a call of `SQLConnection.rollbackToSavepoint()`.
	**/
	public var ROLLBACK_TO_SAVEPOINT = "rollbackToSavepoint";

	/**
		The error arose in a call of `SQLConnection.loadSchema()`.
	**/
	public var SCHEMA = "schema";

	/**
		The error arose in a call of `SQLConnection.setSavepoint()`.
	**/
	public var SET_SAVEPOINT = "setSavepoint";
}
#else
#if air
typedef SQLErrorOperation = flash.errors.SQLErrorOperation;
#end
#end
