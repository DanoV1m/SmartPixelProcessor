"""Independent Python reference; not MATLAB execution."""
import unittest
import numpy as np
from scipy import fft

def matrix_reference(x,fc):
    h,w=x.shape
    a=np.exp(-2j*np.pi*np.outer(np.arange(h),np.arange(h))/h)
    b=np.exp(-2j*np.pi*np.outer(np.arange(w),np.arange(w))/w)
    fy=np.minimum(np.arange(h),h-np.arange(h))/h
    fx=np.minimum(np.arange(w),w-np.arange(w))/w
    gain=np.exp(-(fy[:,None]**2+fx[None,:]**2)/(2*fc**2))
    return (a.conj().T@((a@x@b.T)*gain)@b.conj()/(h*w)).real

def scipy_reference(x,fc):
    fy=fft.fftfreq(x.shape[0]);fx=fft.fftfreq(x.shape[1]);h=np.exp(-(fy[:,None]**2+fx[None,:]**2)/(2*fc**2))
    return fft.ifft2(fft.fft2(x)*h).real

class ReferenceTests(unittest.TestCase):
    def test_odd_even_rectangular(self):
        rng=np.random.default_rng(31)
        for shape in [(3,5),(8,8),(5,8),(8,5),(1,7),(7,1)]:
            for fc in [.08,.17,.5]:
                x=rng.integers(0,256,size=shape);np.testing.assert_allclose(matrix_reference(x,fc),scipy_reference(x,fc),atol=1e-10)
    def test_dc(self):
        np.testing.assert_allclose(matrix_reference(np.full((7,5),128),.08),128,atol=1e-10)
    def test_checkerboard(self):
        x,y=np.meshgrid(np.arange(8),np.arange(8));wave=(-1.)**(x+y);fc=.2
        np.testing.assert_allclose(scipy_reference(128+100*wave,fc),128+100*np.exp(-.5/(2*fc**2))*wave,atol=1e-10)
if __name__=='__main__':unittest.main(verbosity=2)
