package;

import openfl.errors.Error;
import openfl.errors.StackOverflowError;
import utest.Assert;
import utest.Test;

class StackOverflowErrorTest extends Test
{
	public function test_new_()
	{
		var stackOverflowError = new StackOverflowError();
		Assert.notNull(stackOverflowError);
		Assert.isOfType(stackOverflowError, Error);
	}

	public function test_name()
	{
		// Flash Player names an instance of a flash.errors class "Error" (Ruffle's error_tostring_more test);
		// OpenFL's flash.errors classes give their own name, as EOFError and IOError do
		#if flash
		Assert.equals("Error", new StackOverflowError().name);
		#else
		Assert.equals("StackOverflowError", new StackOverflowError().name);
		#end
	}

	public function test_message()
	{
		Assert.equals("", new StackOverflowError().message);
		Assert.equals("boom", new StackOverflowError("boom").message);
	}

	public function test_errorID()
	{
		// Flash Player gives errorID 42 for new StackOverflowError("My Error", 42) (Ruffle's error_tostring_more test)
		Assert.equals(0, new StackOverflowError().errorID);
		Assert.equals(42, new StackOverflowError("My Error", 42).errorID);
	}

	public function test_toString()
	{
		#if flash
		Assert.equals("Error: My Error", Std.string(new StackOverflowError("My Error", 42)));
		#else
		Assert.equals("StackOverflowError", Std.string(new StackOverflowError()));
		Assert.equals("StackOverflowError: My Error", Std.string(new StackOverflowError("My Error", 42)));
		#end
	}

	public function test_catchAsError()
	{
		var caught:Error = null;

		try
		{
			throw new StackOverflowError("boom");
		}
		catch (e:Error)
		{
			caught = e;
		}

		Assert.isOfType(caught, StackOverflowError);
		Assert.equals("boom", caught.message);
	}
}
