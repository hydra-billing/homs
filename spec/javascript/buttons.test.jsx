import React from 'react';
import { createRoot } from 'react-dom/client';
import { act } from 'react-dom/test-utils';
import modulejs from 'modulejs';
import Dispatcher from 'hbw/dispatcher';
import { withDispatcherContext } from 'shared/context/dispatcher';
import { withConnectionContext } from 'shared/context/connection';
import { withTranslationContext } from 'shared/context/translation';
import { withErrorHandlingContext } from 'shared/context/error_handling';
import compose from 'shared/utils/compose';

global.IS_REACT_ACT_ENVIRONMENT = true;
global.modulejs = modulejs;
modulejs.define('React', () => React);
modulejs.define('HBWButton', () => () => null);
require('hbw/components/buttons.js');

describe('Buttons', () => {
  let root;

  const renderButtons = async (props) => {
    const connection = {
      request:   jest.fn().mockResolvedValue({ status: 200, json: async () => ({ buttons: [], bp_running: false }) }),
      serverURL: 'http://example.com/widget'
    };

    const ButtonsWithContext = compose(
      withDispatcherContext({ dispatcher: new Dispatcher() }),
      withConnectionContext({ connection }),
      withTranslationContext({ locale: { code: 'en' } }),
      withErrorHandlingContext()
    )(modulejs.require('HBWButtons'));

    root = createRoot(document.createElement('div'));

    await act(async () => {
      root.render(<ButtonsWithContext entityCode="100500"
                                      entityTypeCode="order"
                                      entityClassCode="crm"
                                      resetProcess={() => {}}
                                      userExists
                                      {...props} />);
    });

    return connection.request;
  };

  afterEach(async () => {
    await act(async () => root.unmount());
  });

  test('starts an autorun process with POST', async () => {
    const request = await renderButtons({ autorunProcessKey: 'support_request' });

    expect(request.mock.calls[0][0]).toMatchObject({
      url:    'http://example.com/widget/buttons',
      method: 'POST',
      data:   {
        entity_code:         '100500',
        entity_type:         'order',
        entity_class:        'crm',
        autorun_process_key: 'support_request'
      }
    });
  });

  test('gets the buttons with GET without autorun', async () => {
    const request = await renderButtons({});

    const [opts] = request.mock.calls[0];
    expect(opts.method).toEqual('GET');
    expect(opts.data).not.toHaveProperty('autorun_process_key');
  });
});
