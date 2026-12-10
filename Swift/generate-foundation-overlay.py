#!/usr/bin/env python3
"""Generate what makes GNUstep's Foundation look like Apple's in Swift.

Swift sees an Objective-C library as its headers declare it.  Apple's
Foundation adds to that: API notes rename classes (NSBundle is Bundle) and
bridge them (NSString is String), its headers declare properties and
nullability, and a Swift overlay adds the rest.  GNUstep's headers declare
nearly everything as methods, with no nullability.

This script compares GNUstep's Foundation headers with Apple's macOS SDK
and writes, for what both have:

  Headers/Foundation/Foundation.apinotes
      Apple's Swift names for classes, protocols and methods, its bridges for
      the types the overlay bridges, and its nullability and parameter types.
      A getter or setter that Apple declares as a property gets a hidden name
      (__gs_...), for the overlay's property to call.

  Swift/Foundation/GeneratedProperties.swift
      Those properties, with Apple's names and types, in extensions.

It needs a Mac with Xcode (for Apple's SDK and its symbol graph) and a
GNUstep cross toolchain made by ProjectCenter's make-toolchain.sh (for
GNUstep's generated headers, and to check the result).  Run it again when
GNUstep's or Apple's headers change, and commit what it writes.

  Swift/generate-foundation-overlay.py --toolchain ~/gnustep-toolchains/debian-trixie-arm64

Properties whose generated code doesn't compile are left out and listed in
Swift/Foundation/excluded-properties.txt, which you can also edit by hand.
"""

import argparse
import json
import os
import re
import shlex
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
BASE = HERE.parent
APINOTES = BASE / 'Headers' / 'Foundation' / 'Foundation.apinotes'
OVERLAY = HERE / 'Foundation'
GENERATED = OVERLAY / 'GeneratedProperties.swift'
EXCLUDED = OVERLAY / 'excluded-properties.txt'

# The classes the overlay bridges (Bridging.swift, and ValueBridging.swift
# for the value types it takes from FoundationEssentials), with Apple's
# Swift type.  Others keep their class in Swift.
BRIDGED = {
    'NSString': 'Swift.String',
    'NSArray': 'Swift.Array',
    'NSDictionary': 'Swift.Dictionary',
    'NSSet': 'Swift.Set',
    'NSURL': 'URL',
    'NSData': 'Data',
    'NSDate': 'Date',
    'NSUUID': 'UUID',
}

# Keywords and qualifiers that can appear in an Objective-C type.
TYPE_WORDS = {
    'id', 'Class', 'SEL', 'void', 'const', 'instancetype', '_Nonnull', '_Nullable',
    '_Null_unspecified', '__kindof', '__autoreleasing', '__unsafe_unretained',
    '__strong', '__weak', 'nullable', 'nonnull', 'struct', 'unsigned', 'signed',
    'char', 'short', 'int', 'long', 'float', 'double', 'BOOL', '_Bool', 'bool',
}


def run(command, **options):
  return subprocess.run(command, check=True, text=True, **options)


def xcode_environment():
  environment = dict(os.environ)
  if 'DEVELOPER_DIR' not in environment:
    for candidate in ('/Applications/Xcode-beta.app/Contents/Developer',
                      '/Applications/Xcode.app/Contents/Developer'):
      if os.path.isdir(candidate):
        environment['DEVELOPER_DIR'] = candidate
        break
  return environment


# --- Apple ---------------------------------------------------------------

def apple_sdk(environment):
  return run(['xcrun', '--sdk', 'macosx', '--show-sdk-path'], env=environment,
             capture_output=True).stdout.strip()


def apple_symbols(environment, sdk, work):
  """Apple's Swift view of Foundation: Swift name and declaration by USR."""
  out = work / 'symbols'
  out.mkdir(exist_ok=True)
  version = run(['xcrun', '--sdk', 'macosx', '--show-sdk-version'], env=environment,
                capture_output=True).stdout.strip()
  run(['xcrun', 'swift-symbolgraph-extract', '-module-name', 'Foundation',
       '-target', 'arm64-apple-macos' + version, '-sdk', sdk, '-output-dir', str(out),
       '-minimum-access-level', 'public'], env=environment, capture_output=True)
  symbols = {}
  for symbol in json.loads((out / 'Foundation.symbols.json').read_text())['symbols']:
    usr = symbol['identifier']['precise']
    if not usr.startswith(('c:objc(', 'c:@')) or '::' in usr:
      continue
    declaration = ''.join(f['spelling'] for f in symbol.get('declarationFragments', []))
    entry = {'kind': symbol['kind']['identifier'], 'title': symbol['names']['title'],
             'path': '.'.join(symbol.get('pathComponents', [])), 'declaration': declaration}
    # Keep the synchronous form where a completion handler method also has an async one.
    if usr in symbols and ' async' in declaration:
      continue
    symbols[usr] = entry
  return symbols


def apple_declarations(environment, sdk, work):
  """Apple's Objective-C declarations: types with nullability, properties."""
  source = work / 'apple.m'
  source.write_text('#import <Foundation/Foundation.h>\n')
  dump = run(['xcrun', 'clang', '-isysroot', sdk, '-x', 'objective-c', '-fsyntax-only',
              '-Xclang', '-ast-dump=json', str(source)], env=environment,
             capture_output=True).stdout
  containers = {}
  functions = containers.setdefault('functions', {})
  variables = containers.setdefault('variables', {})
  for node in json.loads(dump).get('inner', []):
    kind = node.get('kind')
    if kind == 'VarDecl' and node.get('storageClass') == 'extern':
      variables.setdefault(node['name'], node['type']['qualType'])
      continue
    if kind == 'FunctionDecl' and '(' in node.get('type', {}).get('qualType', ''):
      functions.setdefault(node['name'], {
          'result': node['type']['qualType'].split('(')[0].strip(),
          'parameters': [p['type']['qualType'] for p in node.get('inner', []) or []
                         if p.get('kind') == 'ParmVarDecl']})
      continue
    if kind == 'ObjCInterfaceDecl':
      key = ('class', node.get('name'))
    elif kind == 'ObjCCategoryDecl':
      key = ('class', (node.get('interface') or {}).get('name'))
    elif kind == 'ObjCProtocolDecl':
      key = ('protocol', node.get('name'))
    else:
      continue
    members = containers.setdefault(key, {'methods': {}, 'properties': {}})
    for child in node.get('inner', []) or []:
      if child.get('kind') == 'ObjCMethodDecl' and not child.get('isImplicit'):
        parameters = [p['type']['qualType'] for p in child.get('inner', []) or []
                      if p.get('kind') == 'ParmVarDecl']
        members['methods'][('+' if not child.get('instance') else '-', child['name'])] = {
            'result': child['returnType']['qualType'], 'parameters': parameters}
      elif child.get('kind') == 'ObjCPropertyDecl':
        name = child['name']
        getter = (child.get('getter') or {}).get('name') or name
        readonly = child.get('readonly', False)
        setter = (child.get('setter') or {}).get('name')
        if not setter and not readonly:
          setter = 'set' + name[:1].upper() + name[1:] + ':'
        # A class property and an instance property can share a name.
        members['properties'][(name, child.get('class', False))] = {
            'type': child['type']['qualType'], 'getter': getter, 'setter': setter,
            'class': child.get('class', False)}
  return containers


NEWTYPE = re.compile(r"^\| `-SwiftNewTypeAttr 0x\w+ .*\bNK_(Struct|Enum)")
TYPEDEF = re.compile(r"^\|-TypedefDecl 0x\w+ .*? (\w+) 'NSString \*'")


def apple_newtypes(environment, sdk, work):
  """Apple's string typedefs that Swift imports as structs: wrapper by name."""
  dump = run(['xcrun', 'clang', '-isysroot', sdk, '-x', 'objective-c', '-fsyntax-only',
              '-Xclang', '-ast-dump', '-fno-color-diagnostics', str(work / 'apple.m')],
             env=environment, capture_output=True).stdout
  wrappers = {}
  typedef = None
  for line in dump.splitlines():
    if line.startswith('|-'):
      found = TYPEDEF.match(line)
      typedef = found.group(1) if found else None
    elif typedef:
      found = NEWTYPE.match(line)
      if found:
        wrappers[typedef] = found.group(1).lower()
  return wrappers


# --- GNUstep -------------------------------------------------------------

NODE = re.compile(r'^((?:[| ] )*)[|`]-(\w+) ')
METHOD = re.compile(r"ObjCMethodDecl 0x\w+ <.*?> \S+(?: implicit)? ([-+]) (\S+) '")
PROPERTY = re.compile(r"ObjCPropertyDecl 0x\w+ <.*?> \S+ (\w+) '")
ACCESSOR = re.compile(r"(getter|setter) ObjCMethod 0x\w+ '([^']+)'")
NAMED = re.compile(r"(?:ObjCInterfaceDecl|ObjCProtocolDecl|TypedefDecl|EnumDecl|RecordDecl) 0x\w+ .*? (\w+)(?: '.*)?$")
CATEGORY_CLASS = re.compile(r"ObjCInterface 0x\w+ '(\w+)'")
FUNCTION = re.compile(r"FunctionDecl 0x\w+ .*? (\w+) '[^']*\(")
VARIABLE = re.compile(r"VarDecl 0x\w+ .*? (\w+) '([^']*)'")
GNUSTEP_TYPEDEF = re.compile(r"TypedefDecl 0x\w+ .*? (\w+) '([^']*)'")


def gnustep_declarations(toolchain, work):
  """GNUstep's Foundation: members of each class and protocol, type names.

  Each method records where it comes in the headers, since API notes spell
  types that clang reads at the method's declaration: only names declared
  before it can be used.
  """
  source = work / 'gnustep.m'
  source.write_text('#import <Foundation/Foundation.h>\n')
  sysroot = toolchain / 'sysroot'
  # The text dump: the JSON one crashes on protocol methods for Linux targets.
  dump = run([str(toolchain / 'bin' / 'clang'), '-x', 'objective-c', '-fsyntax-only',
              '-fobjc-runtime=gnustep-2.0', '-I', str(BASE / 'Headers'),
              '-I', str(sysroot / 'opt/gnustep/include'), '-Xclang', '-ast-dump',
              '-fno-color-diagnostics', str(source)], capture_output=True).stdout
  containers = {}
  # Where each name is first declared, and where each class is first
  # declared with its type parameters.
  names = {'declared': {}, 'defined': {}, 'functions': {}, 'variables': {}, 'typedefs': {}}
  current = None
  member = None
  method = None
  order = 0
  interface = None

  def container(kind, name):
    return containers.setdefault((kind, name), {'methods': {}, 'properties': {},
                                                'super': None, 'protocols': set()})

  current_typedef = None
  for line in dump.splitlines():
    match = NODE.match(line)
    if not match:
      continue
    if current_typedef and len(match.group(1)) == 2 and match.group(2) in ('SwiftNewTypeAttr', 'SwiftNameAttr'):
      names['typedefs'][current_typedef]['swift'] = True
      continue
    depth = len(match.group(1)) // 2
    kind = match.group(2)
    text = line[match.end(2) - len(kind):]
    if depth == 0:
      order += 1
      current = interface = None
      named = NAMED.match(text)
      if named:
        names['declared'].setdefault(named.group(1), order)
      function = FUNCTION.match(text) if kind == 'FunctionDecl' else None
      if function:
        names['functions'].setdefault(function.group(1), order)
      variable = VARIABLE.match(text) if kind == 'VarDecl' else None
      if variable:
        names['variables'].setdefault(variable.group(1), order)
      typedef = GNUSTEP_TYPEDEF.match(text) if kind == 'TypedefDecl' else None
      if typedef:
        names['typedefs'].setdefault(typedef.group(1), {'order': order, 'type': typedef.group(2),
                                                        'swift': False})
        current_typedef = typedef.group(1)
      else:
        current_typedef = None
      if kind in ('ObjCInterfaceDecl', 'ObjCProtocolDecl') and named:
        current = container('class' if kind == 'ObjCInterfaceDecl' else 'protocol',
                            named.group(1))
        if kind == 'ObjCInterfaceDecl':
          interface = named.group(1)
      elif kind == 'ObjCCategoryDecl':
        current = 'category'
      continue
    if current is None:
      continue
    if depth == 1:
      member = method = None
      if interface and kind == 'ObjCTypeParamDecl':
        names['defined'].setdefault(interface, order)
      if current == 'category':
        found = CATEGORY_CLASS.match(text)
        if found:
          current = container('class', found.group(1))
        continue
      if kind == 'super':
        current['super'] = text.split("'")[1]
        continue
      if kind == 'ObjCProtocol':
        current['protocols'].add(text.split("'")[1])
        continue
      found = METHOD.match(text)
      if found:
        # Accessors of declared properties are named with their property.
        if ' implicit ' not in text.split("'")[0]:
          method = current['methods'].setdefault((found.group(1), found.group(2)),
                                                 {'order': order, 'swift_name': False})
        continue
      found = PROPERTY.match(text)
      if found:
        member = current['properties'].setdefault(found.group(1), {})
    elif depth == 2:
      if member is not None:
        accessor = ACCESSOR.match(text)
        if accessor:
          member[accessor.group(1)] = accessor.group(2)
      if method is not None and kind == 'SwiftNameAttr':
        method['swift_name'] = True
  return containers, names


# --- Generating ----------------------------------------------------------

# The string typedefs Swift imports as structs (Typedefs in the API notes),
# such as NSNotificationName as NSNotification.Name: a method's type can
# name them in place of NSString *.
NEWTYPES = set()


def newtype(objc_type):
  """The wrapped typedef an Apple type is, with its qualifiers, or None."""
  words = [word for word in re.findall(r'[A-Za-z_]\w*', objc_type) if word not in TYPE_WORDS]
  if len(words) == 1 and words[0] in NEWTYPES and '*' not in objc_type and '<' not in objc_type:
    return words[0]
  return None


def known_type(objc_type, names, order):
  """Whether GNUstep declares every name an Apple type spells before order."""
  if '[' in objc_type or '(*' in objc_type or ('(' in objc_type) != ('^' in objc_type):
    return False
  wrapped = newtype(objc_type)
  if wrapped:
    return names['declared'].get(wrapped, order + 1) <= order
  # A block: its parameters' types are checked as the words below.
  if '^' not in objc_type and \
     re.sub(r'<[^<>]*>', '', re.sub(r'<[^<>]*>', '', objc_type)).count('*') != 1:
    return False
  for word in re.findall(r'[A-Za-z_]\w*', objc_type):
    if word in TYPE_WORDS:
      continue
    if names['declared'].get(word, order + 1) > order:
      return False
    # Type arguments need the class's definition, with its parameters.
    if re.search(r'\b%s\s*<' % word, objc_type) and names['defined'].get(word, order + 1) > order:
      return False
  return True


def nullability(objc_type):
  if '_Nullable' in objc_type or objc_type.startswith('nullable '):
    return 'O'
  if '_Nonnull' in objc_type or objc_type.startswith('nonnull '):
    return 'N'
  return None


def is_object(objc_type):
  if newtype(objc_type) or '(^' in objc_type:
    return True
  return ('*' in objc_type and objc_type.lstrip().startswith(('NS', 'id', '__kindof', 'const NS'))) \
      or objc_type.split()[0] in ('id', 'instancetype', 'Class')


def method_notes(kind, selector, gnustep, apple, swift_name, names):
  """API notes for a method GNUstep and Apple both have."""
  entry = {'Selector': selector, 'MethodKind': 'Class' if kind == '+' else 'Instance'}
  order = gnustep['order']
  # GNUstep's header may name it for Swift already.
  if swift_name and not gnustep['swift_name']:
    entry['SwiftName'] = swift_name
  if apple is None:
    return entry
  result = apple['result']
  if is_object(result):
    if known_type(result, names, order) and not result.startswith(('instancetype', 'id')):
      entry['ResultType'] = result
    elif nullability(result):
      entry['NullabilityOfRet'] = nullability(result)
  parameters = []
  for position, objc_type in enumerate(apple['parameters']):
    if not is_object(objc_type):
      continue
    if known_type(objc_type, names, order) and not objc_type.startswith('id'):
      parameters.append({'Position': position, 'Type': objc_type})
    elif nullability(objc_type) and objc_type.count('*') <= 1:
      parameters.append({'Position': position, 'Nullability': nullability(objc_type)})
  if parameters:
    entry['Parameters'] = parameters
  return entry


SWIFT_PROPERTY = re.compile(r'^(class |static )?var `?(\w+)`?: (.+?) \{ get( set)? \}$')


def inherited(gnustep, kind, name):
  """The classes and protocols whose methods a class or protocol redeclares."""
  found = []
  pending = [(kind, name)]
  while pending:
    key = pending.pop()
    members = gnustep.get(key)
    if members is None or key in found:
      continue
    if key != (kind, name):
      found.append(key)
    if members['super']:
      pending.append(('class', members['super']))
    pending.extend(('protocol', protocol) for protocol in members['protocols'])
  return found


def hierarchy_order(gnustep):
  """Protocols, then classes, each after what they inherit from."""
  def depth(key):
    return len(inherited(gnustep, *key))
  return sorted(gnustep, key=lambda key: (key[0] != 'protocol', depth(key), key[1]))


def generate(apple_symbol, apple_decl, wrappers, gnustep, names, excluded):
  typedefs = typedef_notes(apple_symbol, wrappers, names)
  usr_kind = {'class': 'cs', 'protocol': 'pl'}
  classes, protocols, extensions = [], [], []
  # The Swift name each method has, by class or protocol: clang gives a
  # method that redeclares an inherited one the inherited one's name, so it
  # can't have another.
  given = {}
  # The properties each class's extension has: a subclass inherits them.
  shimmed = {}
  for kind, name in hierarchy_order(gnustep):
    members = gnustep[(kind, name)]
    names_here = given.setdefault((kind, name), {})
    inherited_names = {}
    for ancestor in inherited(gnustep, kind, name):
      for member, swift_name in given.get(ancestor, {}).items():
        inherited_names.setdefault(member, swift_name)

    def swift_name_for(member, wanted):
      """wanted, unless the method has an inherited name; None to leave it."""
      if member in inherited_names:
        names_here[member] = inherited_names[member]
        return None if inherited_names[member] != wanted else wanted
      names_here[member] = wanted
      return wanted

    if not name.startswith('NS'):
      continue
    prefix = 'c:objc(%s)%s' % (usr_kind[kind], name)
    own = apple_symbol.get(prefix)
    if own is None:
      continue
    apple = apple_decl.get((kind, name), {'methods': {}, 'properties': {}})
    entry = {'Name': name}
    if own['title'] != name:
      entry['SwiftName'] = own['title']
    if kind == 'class' and name in BRIDGED:
      entry['SwiftBridge'] = BRIDGED[name]
    methods = []
    shims = []
    hidden = set()
    # Apple's properties that GNUstep declares as methods.
    if kind == 'class':
      for (property_name, _), prop in sorted(apple['properties'].items()):
        if property_name in members['properties']:
          continue
        getter_kind = '+' if prop['class'] else '-'
        getter = members['methods'].get((getter_kind, prop['getter']))
        # A getter GNUstep names for Swift itself keeps its name.
        if getter is None or getter['swift_name']:
          continue
        usr = '%s(%s)%s' % (prefix, 'cpy' if prop['class'] else 'py', property_name)
        symbol = apple_symbol.get(usr)
        if symbol is None:
          continue
        swift = SWIFT_PROPERTY.match(symbol['declaration'])
        if not swift or '%s.%s' % (name, property_name) in excluded:
          continue
        static, swift_name, type_text, settable = swift.groups()
        if any(swift_name in shimmed.get(ancestor, ()) for ancestor in inherited(gnustep, kind, name)):
          continue
        hidden_getter = '__gs_%s()' % swift_name
        if (getter_kind, prop['getter']) in inherited_names and \
           inherited_names[(getter_kind, prop['getter'])] != hidden_getter:
          continue
        setter = members['methods'].get((getter_kind, prop['setter'] or '')) if settable else None
        hidden_setter = '__gs_set_%s(_:)' % swift_name
        if setter is not None and (setter['swift_name'] or (
            (getter_kind, prop['setter']) in inherited_names and
            inherited_names[(getter_kind, prop['setter'])] != hidden_setter)):
          setter = None
        methods.append(method_notes(getter_kind, prop['getter'], getter,
                                    {'result': prop['type'], 'parameters': []},
                                    swift_name_for((getter_kind, prop['getter']), hidden_getter),
                                    names))
        hidden.add((getter_kind, prop['getter']))
        accessors = ['    get { return %s%s }' % ('Self.' if static else '', hidden_getter)]
        if setter:
          methods.append(method_notes(getter_kind, prop['setter'], setter,
                                      {'result': 'void', 'parameters': [prop['type']]},
                                      swift_name_for((getter_kind, prop['setter']), hidden_setter),
                                      names))
          hidden.add((getter_kind, prop['setter']))
          accessors.append('    set { %s__gs_set_%s(newValue) }' % ('Self.' if static else '', swift_name))
        shimmed.setdefault((kind, name), set()).add(swift_name)
        shims.append('  // %s.%s\n  public %svar `%s`: %s {\n%s\n  }' % (
            name, property_name, static or '', swift_name, type_text, '\n'.join(accessors)))
    # The methods both declare.
    for member, gnustep_method in sorted(members['methods'].items()):
      if member in hidden:
        continue
      method_kind, selector = member
      usr = '%s(%s)%s' % (prefix, 'cm' if method_kind == '+' else 'im', selector)
      symbol = apple_symbol.get(usr)
      if symbol is None:
        continue
      methods.append(method_notes(method_kind, selector, gnustep_method,
                                  apple['methods'].get(member),
                                  swift_name_for(member, symbol['title']), names))
    if methods:
      entry['Methods'] = methods
    if len(entry) > 1:
      (classes if kind == 'class' else protocols).append(entry)
    if shims:
      extensions.append((name, 'extension %s {\n%s\n}' % (own['title'], '\n\n'.join(shims))))
  classes.sort(key=lambda entry: entry['Name'])
  protocols.sort(key=lambda entry: entry['Name'])
  others = {'Functions': function_notes(apple_decl, names), 'Typedefs': typedefs,
            'Globals': global_notes(apple_symbol, apple_decl, names)}
  return classes, protocols, others, [text for _, text in sorted(extensions)]


def typedef_notes(apple_symbol, wrappers, names):
  """Apple's string typedefs that Swift wraps in structs, as GNUstep has them."""
  entries = []
  NEWTYPES.clear()
  for name, wrapper in sorted(wrappers.items()):
    typedef = names['typedefs'].get(name)
    if typedef is None or typedef['swift'] or typedef['type'].replace(' ', '') != 'NSString*':
      continue
    NEWTYPES.add(name)
    entry = {'Name': name, 'SwiftWrapper': wrapper}
    symbol = apple_symbol.get('c:@T@' + name)
    if symbol and symbol['path'] and symbol['path'] != name:
      entry['SwiftName'] = symbol['path']
    entries.append(entry)
  return entries


def global_notes(apple_symbol, apple_decl, names):
  """Apple's Swift names of the constants both have, such as
  NSBundleDidLoadNotification as Bundle.didLoadNotification, and their types."""
  entries = []
  apple = apple_decl.get('variables', {})
  for name, order in sorted(names['variables'].items()):
    symbol = apple_symbol.get('c:@' + name)
    if symbol is None or name not in apple:
      continue
    entry = {'Name': name}
    wrapped = newtype(apple[name])
    if wrapped and names['declared'].get(wrapped, order + 1) <= order:
      entry['Type'] = apple[name]
    if symbol['path'] and symbol['path'] != name and ('.' not in symbol['path'] or 'Type' in entry):
      entry['SwiftName'] = symbol['path']
    if len(entry) > 1:
      entries.append(entry)
  return entries


def function_notes(apple_decl, names):
  """Apple's nullability of the C functions both have: NSHomeDirectory()
  returns String, not String?."""
  entries = []
  apple = apple_decl.get('functions', {})
  for name in sorted(names['functions']):
    if name not in apple:
      continue
    entry = {'Name': name}
    result = apple[name]['result']
    if is_object(result) and nullability(result):
      entry['NullabilityOfRet'] = nullability(result)
    parameters = [{'Position': position, 'Nullability': nullability(objc_type)}
                  for position, objc_type in enumerate(apple[name]['parameters'])
                  if is_object(objc_type) and nullability(objc_type) and objc_type.count('*') <= 1]
    if parameters:
      entry['Parameters'] = parameters
    if len(entry) > 1:
      entries.append(entry)
  return entries


def yaml_value(value):
  if isinstance(value, int):
    return str(value)
  return "'%s'" % value.replace("'", "''")


def write_yaml(entries, key, out):
  if not entries:
    return
  out.append('%s:' % key)
  for entry in entries:
    out.append('- Name: %s' % yaml_value(entry['Name']))
    for field in ('SwiftName', 'SwiftBridge', 'SwiftWrapper', 'Type', 'NullabilityOfRet'):
      if field in entry:
        out.append('  %s: %s' % (field, yaml_value(entry[field])))
    if key == 'Functions' and entry.get('Parameters'):
      out.append('  Parameters:')
      for parameter in entry['Parameters']:
        out.append('  - Position: %d' % parameter['Position'])
        out.append('    Nullability: %s' % parameter['Nullability'])
    if entry.get('Methods'):
      out.append('  Methods:')
      for method in entry['Methods']:
        out.append('  - Selector: %s' % yaml_value(method['Selector']))
        out.append('    MethodKind: %s' % method['MethodKind'])
        for field in ('SwiftName', 'ResultType', 'NullabilityOfRet'):
          if field in method:
            out.append('    %s: %s' % (field, yaml_value(method[field])))
        if method.get('Parameters'):
          out.append('    Parameters:')
          for parameter in method['Parameters']:
            out.append('    - Position: %d' % parameter['Position'])
            for field in ('Type', 'Nullability'):
              if field in parameter:
                out.append('      %s: %s' % (field, yaml_value(parameter[field])))


def write(classes, protocols, functions, extensions):
  out = ['# Generated by Swift/generate-foundation-overlay.py from GNUstep\'s headers',
         '# and Apple\'s macOS SDK: what makes Foundation look in Swift as it does',
         '# on macOS.  Don\'t edit; run the script again.', '---', 'Name: Foundation']
  write_yaml(classes, 'Classes', out)
  write_yaml(protocols, 'Protocols', out)
  for key in ('Functions', 'Typedefs', 'Globals'):
    write_yaml(functions[key], key, out)
  APINOTES.write_text('\n'.join(out) + '\n')
  OVERLAY.mkdir(exist_ok=True)
  GENERATED.write_text(
      '// Generated by Swift/generate-foundation-overlay.py: Apple\'s properties\n'
      '// that GNUstep declares as methods, calling them by their hidden names\n'
      '// from Foundation.apinotes.  Don\'t edit; run the script again.\n\n'
      + '\n\n'.join(extensions) + '\n')


def read_excluded():
  if not EXCLUDED.exists():
    return {}
  excluded = {}
  for line in EXCLUDED.read_text().splitlines():
    name, _, reason = line.partition('#')
    if name.strip():
      excluded[name.strip()] = reason.strip()
  return excluded


def write_excluded(excluded):
  lines = ['# Properties Swift/generate-foundation-overlay.py leaves out of',
           '# GeneratedProperties.swift because they don\'t compile against GNUstep,',
           '# mostly for types GNUstep or FoundationEssentials lack.  The script adds',
           '# to this list; remove a line to try a property again.']
  lines += ['%s  # %s' % (name, reason) if reason else name
            for name, reason in sorted(excluded.items())]
  EXCLUDED.write_text('\n'.join(lines) + '\n')


ERROR = re.compile(r'^(.*?\.swift):(\d+):\d+: error: (.*)$')


def overlay_errors(toolchain, modules, work):
  """Type-check the overlay against these headers; the errors by file."""
  wrapper = (toolchain / 'bin' / 'swiftc').read_text()
  command = shlex.split(wrapper.rsplit('\nexec ', 1)[1].split('"$@"')[0])
  # The sysroot's headers, with Foundation's and its API notes from here in
  # place of those it has. Not Headers itself: its module.modulemap is for
  # building in the tree.
  prefix_include = next(argument for argument in command
                        if argument.startswith('-I') and argument.endswith('/include'))
  installed = Path(prefix_include[2:])
  headers = work / 'headers'
  shutil.rmtree(headers, ignore_errors=True)
  headers.mkdir()
  for entry in installed.iterdir():
    if entry.name not in ('Foundation', 'GNUstepBase'):
      (headers / entry.name).symlink_to(entry)
  # Each file from here, else as installed (GSConfig.h is made by configure).
  for folder in ('Foundation', 'GNUstepBase'):
    (headers / folder).mkdir()
    for source in (installed / folder, BASE / 'Headers' / folder):
      for entry in source.iterdir() if source.is_dir() else ():
        link = headers / folder / entry.name
        if link.is_symlink():
          link.unlink()
        link.symlink_to(entry)
  command[command.index(prefix_include)] = '-I' + str(headers)
  command += ['-typecheck', '-parse-as-library', '-module-name', 'Foundation',
              '-module-cache-path', str(work / 'module-cache'), '-I', str(modules)]
  command += sorted(str(path) for path in OVERLAY.glob('*.swift'))
  result = subprocess.run(command, capture_output=True, text=True)
  errors = {}
  for line in result.stderr.splitlines():
    match = ERROR.match(line)
    if match:
      errors.setdefault(Path(match.group(1)).name, []).append((int(match.group(2)), match.group(3)))
  if result.returncode != 0 and not errors or 'could not build Objective-C module' in result.stderr:
    sys.exit('error: the overlay doesn\'t compile:\n' + result.stderr[:6000])
  return errors


def property_at(line_number):
  """The Class.property whose generated code holds this line."""
  lines = GENERATED.read_text().splitlines()
  for line in reversed(lines[:line_number]):
    match = re.match(r'^  // (\w+\.\w+)$', line)
    if match:
      return match.group(1)
  return None


def main():
  parser = argparse.ArgumentParser(description=__doc__.split('\n')[0])
  parser.add_argument('--toolchain', required=True, type=Path,
                      help='a cross toolchain from make-toolchain.sh')
  parser.add_argument('--swift-modules', type=Path,
                      help='where FoundationEssentials.swiftmodule is (default: the toolchain\'s)')
  parser.add_argument('--no-check', action='store_true',
                      help='don\'t type-check the overlay, and leave the excluded properties as they are')
  parser.add_argument('--keep', type=Path, help='keep the intermediate files here')
  options = parser.parse_args()
  if options.swift_modules is None:
    options.swift_modules = options.toolchain / 'sysroot/opt/gnustep/lib/swift/linux'
  environment = xcode_environment()
  sdk = apple_sdk(environment)
  with tempfile.TemporaryDirectory() as temporary:
    work = options.keep or Path(temporary)
    work.mkdir(parents=True, exist_ok=True)
    print('Reading Apple\'s Foundation…', file=sys.stderr)
    symbols = apple_symbols(environment, sdk, work)
    declarations = apple_declarations(environment, sdk, work)
    wrappers = apple_newtypes(environment, sdk, work)
    print('Reading GNUstep\'s Foundation…', file=sys.stderr)
    gnustep, names = gnustep_declarations(options.toolchain.expanduser(), work)
    excluded = read_excluded()
    for _ in range(10):
      classes, protocols, functions, extensions = generate(symbols, declarations, wrappers, gnustep, names, excluded)
      write(classes, protocols, functions, extensions)
      if options.no_check:
        break
      print('Checking the overlay…', file=sys.stderr)
      errors = overlay_errors(options.toolchain.expanduser(), options.swift_modules.expanduser(),
                              work)
      others = {name: found for name, found in errors.items() if name != GENERATED.name}
      if others:
        sys.exit('error: the overlay doesn\'t compile:\n' + '\n'.join(
            '%s:%d: %s' % (name, line, message)
            for name, found in sorted(others.items()) for line, message in found))
      failing = {}
      for line, message in errors.get(GENERATED.name, []):
        name = property_at(line)
        if name is None:
          sys.exit('error: %s:%d: %s' % (GENERATED.name, line, message))
        failing.setdefault(name, message)
      if not failing:
        break
      excluded.update(failing)
      write_excluded(excluded)
      print('Leaving out %d properties that don\'t compile.' % len(failing), file=sys.stderr)
    else:
      sys.exit('error: the overlay still doesn\'t compile; see %s' % EXCLUDED)
  methods = sum(len(entry.get('Methods', [])) for entry in classes + protocols)
  print('%d classes, %d protocols, %d methods, %d property extensions' % (
      len(classes), len(protocols), methods, len(extensions)), file=sys.stderr)


if __name__ == '__main__':
  main()
