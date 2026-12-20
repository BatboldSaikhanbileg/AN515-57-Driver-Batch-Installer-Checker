from pathlib import Path
from unittest.mock import patch
from types import SimpleNamespace
import tempfile,contextlib,io
src=(Path(__file__).resolve().parent / 'AN515-57_Install_Drivers.sh').read_text().split("3<<'AN515_PYTHON'\n")[1].split('\nAN515_PYTHON')[0]
ns={'__name__':'fixture'}
exec(src,ns)
with tempfile.TemporaryDirectory() as temp:
 root=Path(temp)
 ns.update(SYS=root,FW=root/'fw',OS_FILE=root/'os',KERNEL='6.8.0-50-generic')
 def put(p,v):
  p=root/p;p.parent.mkdir(parents=True,exist_ok=True);p.write_text(v)
 put('os','ID=linuxmint\nID_LIKE="ubuntu debian"')
 put('class/dmi/id/product_name','Nitro AN515-57')
 with patch('shutil.which',return_value='/usr/bin/test'):
  ns['target']()
 ns.update(FAMILY='ubuntu',ENABLED=True)
 put('class/dmi/id/product_name','Nitro AN515-58')
 try:ns['target']();assert False
 except RuntimeError:pass
 put('class/dmi/id/product_name','Nitro AN515-57')
 def pci(name,v,k,m):
  p=Path('bus/pci/devices')/name
  for f,s in [('vendor',v),('device','43c8'),('class',k+'00')]:put(p/f,'0x'+s)
  (root/p/'driver').symlink_to(root/m)
  if m in ('r8169','iwlwifi'):put(p/'net/eth/flags','1')
  return root/p
 pci('a','8086','0300','i915')
 gpu=pci('b','10de','0302','nouveau')
 wifi=pci('c','8086','0280','iwlwifi')
 pci('d','10ec','0200','r8169')
 audio=pci('e','8086','0403','snd_sof_pci_intel_tgl')
 put('class/input/input1/name','ELAN Touchpad')
 for f,s in [('Class','e0'),('SubClass','01'),('Protocol','01')]:put('bus/usb/devices/1:1/bInterface'+f,s)
 (root/'bus/usb/devices/1:1/driver').symlink_to(root/'btusb')
 def query(*args):
  if args[0]=='ubuntu-drivers':return 'driver : nvidia-driver-570-open - distro non-free recommended'
  if args[0]=='apt-cache':return 'Candidate: 1.0'
  if args[0]=='modinfo' and args[-1]!='nvidia':return 'module'
  return ''
 ns['query']=query
 def plan():
  obj=ns['Scan']();obj.run();return list(obj.plan)
 with patch('shutil.which',return_value='/usr/bin/test'),contextlib.redirect_stdout(io.StringIO()):
  assert plan()==[]
  (gpu/'driver').unlink()
  assert plan()==['nvidia-driver-570-open']
  (wifi/'driver').unlink()
  (audio/'driver').unlink()
  names=plan()
  assert names==['nvidia-driver-570-open','linux-firmware-intel-wireless','firmware-sof-signed'],names
  ns['installed']=lambda p: True
  assert plan()==[]
  ns['installed']=lambda p:False
  ns['candidate']=lambda p:False
  assert plan()==[]
  for answers,expected in [(['q'],0),(['','n'],1),(['2,2','y'],2)]:
   with patch('builtins.input',side_effect=answers), patch('subprocess.run',return_value=SimpleNamespace(stdout='Inst example',returncode=0)) as run:
    ns['repair'](dict.fromkeys(names))
    assert run.call_count==expected
    if expected==2:assert run.call_args.args[0][-1]==names[1] and names[0] not in run.call_args.args[0]
  with patch('builtins.input',return_value=''), patch('subprocess.run',return_value=SimpleNamespace(stdout='Remv conflict',returncode=0)) as run:
   try:ns['repair'](dict.fromkeys(names));assert False
   except RuntimeError:assert run.call_count==1
 print('PASS: model guard, Mint, healthy, NVIDIA, Wi-Fi, SOF, installed, unavailable, cancel, selection, removal')
cases={'ubuntu':'ubuntu','debian':'debian','linuxmint':'debian','kali':'debian','mx':'debian','arch':'arch',
       'manjaro':'arch','cachyos':'arch','endeavouros':'arch','garuda':'arch','nobara':'fedora',
       'fedora':'fedora','opensuse-leap':'suse','opensuse-tumbleweed':'suse','nixos':'nixos',
       'steamos':'steamos','bazzite':'bazzite','opensuse-microos':'image','alpine':'unknown'}
for name,expected in cases.items():
 assert ns['detect']({'ID':name})==expected,name
assert ns['detect']({'ID':'linuxmint','ID_LIKE':'ubuntu debian'})=='ubuntu'
assert ns['detect']({'ID':'fedora','VARIANT_ID':'silverblue'})=='atomic'
assert ns['detect']({'ID':'fedora'},True)=='image'
assert ns['detect']({'ID':'bazzite','ID_LIKE':'fedora'})=='bazzite'
assert ns['detect']({'ID':'steamos','ID_LIKE':'arch'})=='steamos'
ns.update(installed=lambda name:False,candidate=lambda name:True)
with contextlib.redirect_stdout(io.StringIO()):
 for family,command in [('arch','pacman'),('fedora','dnf'),('suse','zypper'),('debian','apt-get'),('ubuntu','apt-get')]:
  ns.update(FAMILY=family,ENABLED=True,DISTRO=family,query=lambda *args: 'firmware 1 1024' if args[0]=='pacman' else '')
  obj=ns['Scan']()
  obj.firmware(0,'fixture')
  obj.firmware(0,'fixture')
  assert list(obj.plan)==[ns['PACKAGES'][family][0].split()[0]]
  for confirm in ('n','y'):
   with patch('builtins.input',side_effect=['',confirm]), patch('subprocess.run',return_value=SimpleNamespace(stdout='Inst example',returncode=0)) as run:
    ns['repair'](obj.plan)
    calls=[x.args[0] for x in run.call_args_list if '-s' not in x.args[0]]
    assert len(calls)==int(confirm=='y')
    if calls:assert command in calls[0] and calls[0][-1]==list(obj.plan)[0]
 for key in ('steamos','atomic','image','nixos','bazzite','unknown'):
  ns.update(FAMILY=key,ENABLED=False)
  obj=ns['Scan']()
  obj.nvidia('2520')
  obj.firmware(0,'fixture')
  assert not obj.plan
  with patch('subprocess.run') as run:
   try:ns['repair']({'fake':[]});assert False
   except RuntimeError:pass
   assert not run.called
print('PASS: distribution matrix, package selection, consent and scan-only guards')
