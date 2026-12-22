package;

import openfl.system.ApplicationDomain;
import openfl.system.JPEGLoaderContext;
import openfl.system.LoaderContext;
import openfl.system.SecurityDomain;
import utest.Assert;
import utest.Test;

// The expected values are what AIR 32 gives
class JPEGLoaderContextTest extends Test
{
	public function test_new_()
	{
		var context = new JPEGLoaderContext();
		Assert.isOfType(context, LoaderContext);
		Assert.equals(0.0, context.deblockingFilter);
		Assert.isFalse(context.checkPolicyFile);
		Assert.isNull(context.applicationDomain);
		Assert.isNull(context.securityDomain);

		var domain = ApplicationDomain.currentDomain;
		var security = SecurityDomain.currentDomain;
		context = new JPEGLoaderContext(0.5, true, domain, security);
		Assert.equals(0.5, context.deblockingFilter);
		Assert.isTrue(context.checkPolicyFile);
		Assert.equals(domain, context.applicationDomain);
		Assert.equals(security, context.securityDomain);
	}

	public function test_deblockingFilter()
	{
		// values out of the range from 0 to 1 are kept
		var context = new JPEGLoaderContext(7);
		Assert.equals(7.0, context.deblockingFilter);
		context.deblockingFilter = -4;
		Assert.equals(-4.0, context.deblockingFilter);
	}
}
