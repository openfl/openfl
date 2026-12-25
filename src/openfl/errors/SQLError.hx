package openfl.errors;

#if (!flash && (!flash_doc_gen || air_doc_gen))
/**
	A SQLError object says what went wrong in an operation of a SQLConnection or
	SQLStatement object. With a connection opened by `SQLConnection.open()` the
	operation throws it; with one opened by `SQLConnection.openAsync()` it comes
	in the `error` property of a SQLErrorEvent object, or as the argument of the
	Responder object's `status` function.

	The `errorID` and `message` properties give the kind of error, such as #3115,
	"SQL Error.", and the `details()` method what it was about. The `detailID`
	and `detailArguments` properties hold the same in a form that a program can
	use, to show the details in another language for instance.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class SQLError extends Error
{
	/**
		The parts of the `details` text that are about this one error, such as
		the name of a table that does not exist, in the order in which
		they stand in the text. The array is empty if there are none.
	**/
	public var detailArguments(default, null):Array<String>;

	/**
		The number of the `details` text, or -1 if it has none.
	**/
	public var detailID(default, null):Int;

	/**
		The operation that failed, one of the constants of the
		SQLErrorOperation class.
	**/
	public var operation(default, null):SQLErrorOperation;

	@:noCompletion private var __details:String;

	/**
		Creates a SQLError object that can be thrown or used with a
		SQLErrorEvent object. An application has no need to: the
		SQLConnection and SQLStatement classes create them.

		@param operation  The operation that failed, one of the constants of
						  the SQLErrorOperation class.
		@param details    What the error was about.
		@param message    A string associated with the error object.
		@param id         A reference number to associate with the message.
		@param detailID   A reference number to associate with the details.
		@param detailArgs The parts of the details that are about this one
						  error.
	**/
	public function new(operation:SQLErrorOperation, details:String = "", message:String = "", id:Int = 0, detailID:Int = -1, detailArgs:Array<Dynamic> = null)
	{
		super(message, id);

		this.operation = operation;
		__details = details;
		this.detailID = detailID;
		detailArguments = detailArgs == null ? [] : cast detailArgs;
	}

	/**
		What the error was about: the text that is wrong in a statement, the
		constraint that a row breaks. It is an empty string if there is nothing
		to add to the message.

		In ActionScript 3.0 this is a property. Haxe's Exception class, of which
		every error is, has a method with the name.
	**/
	public #if (haxe_ver >= "4.1.0") override #end function details():String
	{
		return __details;
	}

	/**
		Returns the error's message, details, operation and, if it has one, the
		number of its details.
	**/
	public override function toString():String
	{
		var text = "SQLError: '" + message + "', details:'" + __details + "', operation:'" + operation + "'";
		return detailID == -1 ? text : text + ", detailID:'" + detailID + "'";
	}
}
#else
#if air
typedef SQLError = flash.errors.SQLError;
#end
#end
