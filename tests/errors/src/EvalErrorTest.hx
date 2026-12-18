package;

import openfl.errors.Error;
import openfl.errors.EvalError;
import utest.Assert;
import utest.Test;

class EvalErrorTest extends Test
{
	public function test_new_()
	{
		var evalError = new EvalError();
		Assert.notNull(evalError);
		Assert.isOfType(evalError, Error);
	}

	public function test_name()
	{
		Assert.equals("EvalError", new EvalError().name);
	}

	public function test_message()
	{
		Assert.equals("", new EvalError().message);
		Assert.equals("boom", new EvalError("boom").message);
	}

	// Flash Player gives errorID 42 for new EvalError("My Error", 42) (Ruffle's error_tostring_more test)
	public function test_errorID()
	{
		Assert.equals(0, new EvalError().errorID);
		Assert.equals(1066, new EvalError("boom", 1066).errorID);
	}

	public function test_toString()
	{
		// as in Flash: the name, then the message if there is one
		Assert.equals("EvalError", Std.string(new EvalError()));
		Assert.equals("EvalError: boom", Std.string(new EvalError("boom")));
	}

	public function test_catchAsError()
	{
		var caught:Error = null;

		try
		{
			throw new EvalError("boom");
		}
		catch (e:Error)
		{
			caught = e;
		}

		Assert.isOfType(caught, EvalError);
		Assert.equals("boom", caught.message);
	}
}
