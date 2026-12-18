package;

import openfl.errors.Error;
import openfl.errors.VerifyError;
import utest.Assert;
import utest.Test;

class VerifyErrorTest extends Test
{
	public function test_new_()
	{
		var verifyError = new VerifyError();
		Assert.notNull(verifyError);
		Assert.isOfType(verifyError, Error);
	}

	public function test_name()
	{
		Assert.equals("VerifyError", new VerifyError().name);
	}

	public function test_message()
	{
		Assert.equals("", new VerifyError().message);
		Assert.equals("boom", new VerifyError("boom").message);
	}

	// Flash Player gives errorID 42 for new VerifyError("My Error", 42) (Ruffle's error_tostring_more test)
	public function test_errorID()
	{
		Assert.equals(0, new VerifyError().errorID);
		Assert.equals(1014, new VerifyError("boom", 1014).errorID);
	}

	public function test_toString()
	{
		// as in Flash: the name, then the message if there is one
		Assert.equals("VerifyError", Std.string(new VerifyError()));
		Assert.equals("VerifyError: boom", Std.string(new VerifyError("boom")));
	}

	public function test_catchAsError()
	{
		var caught:Error = null;

		try
		{
			throw new VerifyError("boom");
		}
		catch (e:Error)
		{
			caught = e;
		}

		Assert.isOfType(caught, VerifyError);
		Assert.equals("boom", caught.message);
	}
}
