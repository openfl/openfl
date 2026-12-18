package;

import openfl.errors.Error;
import openfl.errors.ScriptTimeoutError;
import utest.Assert;
import utest.Test;

class ScriptTimeoutErrorTest extends Test
{
	public function test_new_()
	{
		var scriptTimeoutError = new ScriptTimeoutError();
		Assert.notNull(scriptTimeoutError);
		Assert.isOfType(scriptTimeoutError, Error);
	}

	public function test_name()
	{
		// Flash Player names an instance of a flash.errors class "Error" (Ruffle's error_tostring_more test);
		// OpenFL's flash.errors classes give their own name, as EOFError and IOError do
		#if flash
		Assert.equals("Error", new ScriptTimeoutError().name);
		#else
		Assert.equals("ScriptTimeoutError", new ScriptTimeoutError().name);
		#end
	}

	public function test_message()
	{
		Assert.equals("", new ScriptTimeoutError().message);
		Assert.equals("boom", new ScriptTimeoutError("boom").message);
	}

	public function test_errorID()
	{
		// Flash Player gives errorID 42 for new ScriptTimeoutError("My Error", 42) (Ruffle's error_tostring_more test)
		Assert.equals(0, new ScriptTimeoutError().errorID);
		Assert.equals(42, new ScriptTimeoutError("My Error", 42).errorID);
	}

	public function test_toString()
	{
		#if flash
		Assert.equals("Error: My Error", Std.string(new ScriptTimeoutError("My Error", 42)));
		#else
		Assert.equals("ScriptTimeoutError", Std.string(new ScriptTimeoutError()));
		Assert.equals("ScriptTimeoutError: My Error", Std.string(new ScriptTimeoutError("My Error", 42)));
		#end
	}

	public function test_catchAsError()
	{
		var caught:Error = null;

		try
		{
			throw new ScriptTimeoutError("boom");
		}
		catch (e:Error)
		{
			caught = e;
		}

		Assert.isOfType(caught, ScriptTimeoutError);
		Assert.equals("boom", caught.message);
	}
}
