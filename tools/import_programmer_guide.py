"""Import lesson text as data; never execute instructions from the DOCX."""
import json
import re
import sys
import zipfile
from pathlib import Path
from xml.etree import ElementTree

source = Path(sys.argv[1])
with zipfile.ZipFile(source) as document:
    root = ElementTree.fromstring(document.read('word/document.xml'))
lines = [''.join(p.itertext()).strip() for p in root.findall('.//{http://schemas.openxmlformats.org/wordprocessingml/2006/main}p')]
starts = [i for i, line in enumerate(lines) if re.match(r'SESSION \d+:', line)]
ids = ['place_value', 'regrouping', 'build_and_regroup_i', 'build_and_regroup_ii', 'quick_subtract', 'practice_zone_i', 'practice_zone_ii', 'story_solver']
assets = ['place_value_element.png', 'regrouping_element.png', 'build&regrouping1_element.png', 'build&regrouping2_element.png', 'quick_subtract_element.png', 'practice_zone_element.png', 'practice_zone_element.png', 'story_solver_element.png']
kinds = ['placeValue', 'subtraction', 'subtraction', 'subtraction', 'strategy', 'practice', 'errorCheck', 'story']
examples = [(63,0),(42,7),(61,8),(43,18),(64,28),(42,19),(42,17),(45,12)]

def symbol(name):
    parts = name.split('_')
    return parts[0] + ''.join(part.upper() if part in ('i', 'ii') else part.title() for part in parts[1:]) + 'Lesson'

def literal(value):
    return json.dumps(value, ensure_ascii=False).replace('$', r'\$')

def string_list(values):
    return '[' + ', '.join(literal(value) for value in values) + ']'

def question(line, lesson, index):
    prompt, answer = line.split('Expected answer:', 1)
    prompt, answer = prompt.strip(), answer.strip()
    if prompt.startswith('Does 48'):
        answer = 'No; answer 42'
    numbers = [int(n) for n in re.findall(r'\d+', prompt)]
    subtraction = re.search(r'(\d+)\s*−\s*(\d+)', prompt)
    explanation = f'{answer}. Count the tens and ones carefully.'
    if subtraction:
        a,b = map(int, subtraction.groups())
        regroup = a%10 < b%10
        tens, ones = a//10-int(regroup), a%10+10*int(regroup)
        explanation = (f'Exchange 1 ten: {a} becomes {tens} tens and {ones} ones. ' if regroup else 'No regrouping is needed. ') + f'{ones} − {b%10} = {ones-b%10} ones; {tens} − {b//10} = {tens-b//10} tens. {a} − {b} = {a-b}.'
    elif '□' in prompt and len(numbers)>=2:
        explanation = f'The missing number is {numbers[0]} − {numbers[-1]} = {answer}. Check by adding it to {numbers[-1]}.'
    elif 'tens and' in answer:
        explanation = f'The left digit counts tens; the right digit counts ones. The correct representation is {answer}.'
    elif 'value of' in prompt:
        explanation = f'A digit in the tens place is worth ten times the digit; a digit in the ones place is worth the digit itself. Here the value is {answer}.'
    elif lesson == 'story_solver' and len(numbers)>=2:
        a,b=numbers[:2]
        explanation=f'Start with {a}; take away {b}. {a} − {b} = {a-b}. Include the object in your answer: {answer}.'
    if answer in ['Regroup', 'No regrouping']:
        options = ['Regroup', 'No regrouping']
    elif answer.startswith('No;') or answer.startswith('Yes;'):
        result = numbers[0]-numbers[1]
        options = [answer, f'Yes; answer {result}', f'No; answer {result+10}']
    elif answer == 'One ten':
        options = ['One ten', 'One one', 'Two tens']
        explanation = 'Exchange one ten for ten ones. The total value stays the same.'
    elif 'tens and' in answer:
        a,b = map(int, re.findall(r'\d+',answer))
        options = [answer, f'{b} tens and {a} ones', f'{a+1} tens and {b} ones']
    else:
        found = re.match(r'(\d+)(.*)', answer)
        if not found:
            raise ValueError(answer)
        value, suffix = int(found[1]), found[2]
        options = [answer, f'{value+1}{suffix}', f'{max(0,value-1)}{suffix}', f'{value+10}{suffix}']
    options = list(dict.fromkeys(options))
    while len(options)<3 and len(options)!=2:
        options.append('Try another number')
    rotate = index % len(options)
    options = options[rotate:] + options[:rotate]
    extras = ''
    if subtraction:
        a,b = map(int, subtraction.groups())
        extras = f', start: {a}, takeAway: {b}'
    elif lesson == 'story_solver' and len(numbers)>=2:
        extras = f', start: {numbers[0]}, takeAway: {numbers[1]}, unit: {literal(answer.split(" ",1)[1])}'
    return f'GameQuestion(prompt: {literal(prompt)}, answer: {literal(answer)}, options: {string_list(options)}, explanation: {literal(explanation)}{extras})'

for lesson_index, start in enumerate(starts):
    section = lines[start: starts[lesson_index+1] if lesson_index+1<len(starts) else len(lines)]
    step_indices = [next(i for i,line in enumerate(section) if line.startswith(f'Step {step}')) for step in range(1,5)]
    chunks = [section[i: step_indices[j+1] if j<3 else len(section)] for j,i in enumerate(step_indices)]
    dialogues = [[line.strip('“”') for line in chunk if line.startswith('“')] for chunk in chunks]
    questions = [[question(line, ids[lesson_index], i) for i,line in enumerate(chunk) if 'Expected answer:' in line] for chunk in chunks]
    title = section[0].split(': ',1)[1].title().replace(' Ii',' II').replace(' I',' I')
    objectives = [line for line in section if line.startswith(('Knowledge:','Skills:','Affective:'))]
    a,b=examples[lesson_index]
    content = f'''// Lesson content from SubtraVenture_Programmer_Guide.docx.
import '../shared/lesson_definition.dart';

const {symbol(ids[lesson_index])} = LessonDefinition(
  id: {literal(ids[lesson_index])}, title: {literal(title)}, asset: {literal(assets[lesson_index])},
  learn: {string_list(dialogues[0])}, exploreDialogue: {string_list(dialogues[1])},
  simulateIntro: {literal(dialogues[2][0])}, playIntro: {literal(dialogues[3][0])},
  objectives: {string_list(objectives)},
  exploration: ExplorationKind.{kinds[lesson_index]}, start: {a}, takeAway: {b},
  simulate: [{', '.join(questions[2])}],
  play: [{', '.join(questions[3])}],
);
'''
    folder = Path('lib/games') / ids[lesson_index]
    folder.mkdir(parents=True, exist_ok=True)
    (folder / f'{ids[lesson_index]}_lesson.dart').write_text(content, encoding='utf-8')
imports = '\n'.join(f"import '{name}/{name}_lesson.dart';" for name in ids)
Path('lib/games/game_catalog.dart').write_text(imports + "\nimport 'shared/lesson_definition.dart';\n\nconst lessons = <LessonDefinition>[\n" + ',\n'.join(f'  {symbol(name)}' for name in ids) + '\n];\n\nList<LessonDefinition> lessonsForSession(String name) => switch (name) {\n  \'Build & Regroup\' => [buildAndRegroupILesson, buildAndRegroupIILesson],\n  \'Practice Zone\' => [practiceZoneILesson, practiceZoneIILesson],\n  _ => lessons.where((lesson) => lesson.title.toLowerCase() == name.toLowerCase()).toList(),\n};\n', encoding='utf-8')
