import { InputProps } from '../types';

export function createInput(props: InputProps): HTMLElement {
  const wrapper = document.createElement('div');
  wrapper.className = 'input-wrapper';

  const labelId = `label-${props.id}`;
  const helperId = `helper-${props.id}`;
  const errorId = `error-${props.id}`;

  const label = document.createElement('label');
  label.id = labelId;
  label.htmlFor = props.id;
  label.className = 'input-label';
  label.textContent = props.label + (props.isRequired ? ' *' : '');
  wrapper.appendChild(label);

  const container = document.createElement('div');
  container.className = 'input-container';

  const input = document.createElement('input');
  input.id = props.id;
  input.type = props.type || 'text';
  input.className = `input-field ${props.error ? 'input-field--error' : ''}`;
  input.placeholder = props.placeholder || '';
  input.value = props.value || '';
  input.disabled = !!props.isDisabled;
  if (props.isRequired) input.required = true;

  // ARIA Accessibility Attributes
  const describedBy: string[] = [];
  if (props.helperText) describedBy.push(helperId);
  if (props.error) {
    describedBy.push(errorId);
    input.setAttribute('aria-invalid', 'true');
  }
  if (describedBy.length > 0) {
    input.setAttribute('aria-describedby', describedBy.join(' '));
  }

  if (props.onChange) {
    input.addEventListener('input', (e) => {
      const val = (e.target as HTMLInputElement).value;
      props.onChange?.(val);
    });
  }

  container.appendChild(input);
  wrapper.appendChild(container);

  if (props.error) {
    const errorEl = document.createElement('span');
    errorEl.id = errorId;
    errorEl.className = 'input-helper input-helper--error';
    errorEl.setAttribute('role', 'alert');
    errorEl.textContent = props.error;
    wrapper.appendChild(errorEl);
  } else if (props.helperText) {
    const helperEl = document.createElement('span');
    helperEl.id = helperId;
    helperEl.className = 'input-helper';
    helperEl.textContent = props.helperText;
    wrapper.appendChild(helperEl);
  }

  return wrapper;
}
