import dbus, dbus.service
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib
import os
from pathlib import Path
DBusGMainLoop(set_as_default=True)
bus=dbus.SessionBus()
name=dbus.service.BusName('org.freedesktop.portal.Desktop',bus=bus)
path='/org/freedesktop/portal/desktop'
iface='org.freedesktop.portal.Inhibit'
class Request(dbus.service.Object):
 @dbus.service.signal('org.freedesktop.portal.Request',signature='ua{sv}')
 def Response(self,result,options):pass
 @dbus.service.method('org.freedesktop.portal.Request',in_signature='',out_signature='')
 def Close(self):pass
class Portal(dbus.service.Object):
 def __init__(self):
  super().__init__(name,path);self.sessions=[];self.requests=[];self.acks=0
 @dbus.service.method('org.freedesktop.DBus.Properties',in_signature='ss',out_signature='v')
 def Get(self,i,p):
  return dbus.UInt32(3)
 @dbus.service.method('org.freedesktop.DBus.Properties',in_signature='s',out_signature='a{sv}')
 def GetAll(self,i):return {'version':dbus.UInt32(3)}
 @dbus.service.method(iface,in_signature='sa{sv}',out_signature='o',sender_keyword='sender')
 def CreateMonitor(self,w,options,sender):
  token=sender[1:].replace('.','_')
  request=path+'/request/'+token+'/'+str(options['handle_token'])
  session=path+'/session/'+token+'/'+str(options['session_handle_token'])
  r=Request(name,request);self.requests.append(r);self.sessions.append(session)
  def respond():
   r.Response(dbus.UInt32(0),{'session_handle':dbus.String(session)})
   print('MONITOR',flush=True);return False
  GLib.timeout_add(100,respond)
  return dbus.ObjectPath(request)
 @dbus.service.method(iface,in_signature='o',out_signature='')
 def QueryEndResponse(self,session):
  self.acks+=1;print('ACK',flush=True)
 @dbus.service.signal(iface,signature='oa{sv}')
 def StateChanged(self,session,state):pass
 @dbus.service.method('org.postapollo.FixtureMonitor',in_signature='u',out_signature='u')
 def Emit(self,state):
  for session in self.sessions:
   self.StateChanged(dbus.ObjectPath(session),{'session-state':dbus.UInt32(state),'screensaver-active':dbus.Boolean(False)})
  print('STATE',state,flush=True)
  return dbus.UInt32(len(self.sessions))
portal=Portal()
print('READY',flush=True)
GLib.MainLoop().run()
