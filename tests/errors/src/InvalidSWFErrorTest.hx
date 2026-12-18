package;

import openfl.errors.Error;
import openfl.errors.InvalidSWFError;
import utest.Assert;
import utest.Test;

class InvalidSWFErrorTest extends Test
{
	public function test_new_()
	{
		var invalidSWFError = new InvalidSWFError();
		Assert.notNull(invalidSWFError);
		Assert.isOfType(invalidSWFError, Error);
	}

	public function test_name()
	{
		// Flash Player names an instance of a flash.errors class "Error" (Ruffle's error_tostring_more test);
		// OpenFL's flash.errors classes give their own name, as EOFError and IOError do
		#if flash
		Assert.equals("Error", new InvalidSWFError().name);
		#else
		Assert.equals("InvalidSWFError", new InvalidSWFError().name);
		#end
	}

	public function test_message()
	{
		Assert.equals("", new InvalidSWFError().message);
		Assert.equals("boom", new InvalidSWFError("boom").message);
	}

	public function test_errorID()
	{
		// Flash Player gives errorID 42 for new InvalidSWFError("My Error", 42) (Ruffle's error_tostring_more test)
		Assert.equals(0, new InvalidSWFError().errorID);
		Assert.equals(42, new InvalidSWFError("My Error", 42).errorID);
	}

	public function test_toString()
	{
		#if flash
		Assert.equals("Error: My Error", Std.string(new InvalidSWFError("My Error", 42)));
		#else
		Assert.equals("InvalidSWFError", Std.string(new InvalidSWFError()));
		Assert.equals("InvalidSWFError: My Error", Std.string(new InvalidSWFError("My Error", 42)));
		#end
	}

	public function test_catchAsError()
	{
		var caught:Error = null;

		try
		{
			throw new InvalidSWFError("boom");
		}
		catch (e:Error)
		{
			caught = e;
		}

		Assert.isOfType(caught, InvalidSWFError);
		Assert.equals("boom", caught.message);
	}
}
