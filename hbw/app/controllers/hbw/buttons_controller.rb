module HBW
  class ButtonsController < APIController
    def index
      # A GET must not change state: the widget starts an autorun process with POST
      unless autorun_process_key.nil?
        logger.warn("autorun_process_key #{autorun_process_key.inspect} in a GET of buttons is ignored, " \
                    'the process is not started: the widget starts it with POST')
      end

      render json: buttons.to_json
    end

    def create
      if autorun_process_key.nil?
        widget.start_bp(current_user_identifier,
                        bp_code,
                        entity_identifier,
                        entity_class,
                        initial_variables)

        render json: buttons.to_json
      else
        widget.try_to_start_bp(current_user_identifier,
                               autorun_process_key,
                               entity_identifier,
                               entity_class,
                               initial_variables)

        render json: {buttons: [], bp_running: true}.to_json
      end
    end

    private

    def buttons
      user_identifier = if sso_enabled?
                          token_user_identifier || current_user_identifier
                        else
                          current_user_identifier
                        end
      widget.bp_buttons(entity_identifier, entity_type, entity_class, user_identifier)
    end

    def bp_code
      params.require(:bp_code)
    end
  end
end
